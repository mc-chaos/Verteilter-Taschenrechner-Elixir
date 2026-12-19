defmodule Backend.FailureTest do
  @moduledoc """
  Acceptance tests for failure and restart behaviour of the backend.

  Outages are simulated with throwaway PostgreSQL and Redis containers that
  this module owns: it starts them on free ports, stops them to provoke the
  failure, and removes them in `on_exit`. The assertions are on the contract
  (an error instead of a hang, a surviving supervision tree, recovery) and on
  the durable row, not on internal state.
  """

  use ExUnit.Case, async: false

  import Ecto.Query, only: [from: 2]

  alias Backend.{Calculation, Calculations, Job, RedisConnection, Repo, Server}

  @db_image "docker.io/library/postgres:16-alpine"
  @mq_image "docker.io/library/redis:7-alpine"
  @migrations Path.expand("../../priv/repo/migrations", __DIR__)

  # Overall deadline for the database-down answer. The server itself bounds
  # the outage path (see the pool queue bounds in setup_all), but the test
  # polls instead of trusting one short yield: on a loaded CI runner the
  # scheduler can delay the task, and the assertion is about the answer, not
  # its speed.
  @answer_deadline_ms 15_000

  setup_all do
    engine = System.find_executable("podman") || raise "podman is required for the failure tests"

    db_port = free_port()
    mq_port = free_port()
    suffix = "#{:os.getpid()}-#{System.unique_integer([:positive])}"
    db = "vt-failure-db-#{suffix}"
    mq = "vt-failure-mq-#{suffix}"

    podman!(engine, [
      "run",
      "-d",
      "--name",
      db,
      "-p",
      "127.0.0.1:#{db_port}:5432",
      "-e",
      "POSTGRES_USER=calculator",
      "-e",
      "POSTGRES_PASSWORD=replace-me",
      "-e",
      "POSTGRES_DB=calculator_dev",
      "-e",
      "POSTGRES_HOST_AUTH_METHOD=scram-sha-256",
      @db_image
    ])

    podman!(engine, [
      "run",
      "-d",
      "--name",
      mq,
      "-p",
      "127.0.0.1:#{mq_port}:6379",
      @mq_image,
      "redis-server",
      "--save",
      "",
      "--appendonly",
      "no"
    ])

    wait_for_db!(engine, db)
    wait_for_mq!(engine, mq)

    previous_repo = Application.get_env(:backend, Repo)
    previous_redis = Application.get_env(:backend, :redis)

    Application.put_env(
      :backend,
      Repo,
      Keyword.merge(previous_repo,
        hostname: "localhost",
        port: db_port,
        username: "calculator",
        password: "replace-me",
        database: "calculator_dev",
        # DBConnection drops queued checkouts once the queue time reaches
        # twice queue_target (1 s here), measured over queue_interval. That
        # is what bounds a request stuck behind a stopped database: the
        # default 10 s would let it wait past the server's own 5 s call
        # budget, turning the documented error answer into a caller timeout.
        # The query timeout stays above the server's 1 s retry window so the
        # server, not the checkout, decides the answer.
        timeout: 2_000,
        queue_target: 500,
        queue_interval: 1_000
      )
    )

    Application.put_env(:backend, :redis, host: "localhost", port: mq_port)

    on_exit(fn ->
      restore_env(:backend, Repo, previous_repo)
      restore_env(:backend, :redis, previous_redis)
      System.cmd(engine, ["rm", "-f", db, mq], stderr_to_stdout: true)
    end)

    %{engine: engine, db: db, mq: mq, db_port: db_port, mq_port: mq_port}
  end

  setup %{engine: engine, db: db, mq: mq, db_port: db_port, mq_port: mq_port} do
    ensure_running(engine, db)
    ensure_running(engine, mq)
    wait_for_db!(engine, db)
    wait_for_mq!(engine, mq)

    if Process.whereis(Repo) == nil do
      start_supervised!(Repo)
    end

    Ecto.Migrator.run(Repo, @migrations, :up, all: true, log: false)
    Ecto.Adapters.SQL.query!(Repo, "TRUNCATE TABLE calculations", [])

    if Process.whereis(RedisConnection) == nil do
      start_supervised!({Redix, name: RedisConnection, host: "localhost", port: mq_port})
    end

    :ok
  end

  test "database down: a request is answered with an error instead of crashing the server",
       %{engine: engine, db: db} do
    supervisor = Process.whereis(Backend.Supervisor)
    server = Process.whereis(Server)
    assert is_pid(supervisor)
    assert is_pid(server)

    podman!(engine, ["stop", db])
    on_exit(fn -> podman!(engine, ["start", db]) end)

    # Not linked to the test process: the caller of a crashed server exits,
    # the test observes the outcome. The call itself waits without a timeout
    # so the pool queue bounds decide when the server answers; the 15 s poll
    # deadline below stays the only deadline of this test.
    task =
      Task.Supervisor.async_nolink(Backend.TaskSupervisor, fn ->
        GenServer.call(
          server,
          {:calculate, 1, 2, "+", %{subject: "test-user", roles: []}, nil},
          :infinity
        )
      end)

    deadline = System.monotonic_time(:millisecond) + @answer_deadline_ms
    outcome = await_answer(task, deadline)

    # The contract of Server.calculate/4 is {:ok, _} | {:error, message}.
    assert {:ok, {:error, message}} = outcome
    assert is_binary(message)

    # The server and its supervisor are not casualties of the outage.
    assert Process.whereis(Server) == server
    assert Process.whereis(Backend.Supervisor) == supervisor

    podman!(engine, ["start", db])
    wait_for_db!(engine, db)

    # The pool may back off after the outage; restarting it is the operator
    # action that resets the backoff.
    stop_supervised!(Repo)
    start_supervised!(Repo)

    assert {:ok, %{result: "3"}} =
             Server.calculate(1, 2, "+", %{subject: "test-user", roles: []})
  end

  test "queue down: a calculation fails cleanly, is stored as failed and does not hang",
       %{engine: engine, mq: mq} do
    podman!(engine, ["stop", mq])

    {elapsed_us, result} =
      :timer.tc(fn -> Server.calculate(1, 2, "+", %{subject: "test-user", roles: []}) end)

    assert {:error, message} = result
    assert message =~ "could not publish calculation"
    assert elapsed_us < 2_000_000

    assert Process.whereis(Server) != nil

    row =
      Repo.one(from(c in Calculation, order_by: [desc: c.inserted_at, desc: c.id], limit: 1))

    assert row.status == "failed"
    assert row.error == message
  end

  test "restart: history is still served from PostgreSQL after the backend restarts" do
    ids =
      for i <- 1..3 do
        job = job(i)
        {:ok, _} = Calculations.accept(job)
        {:ok, _} = Calculations.complete(job.id, i)
        job.id
      end

    Supervisor.terminate_child(Backend.Supervisor, Server)
    stop_supervised!(Repo)

    start_supervised!(Repo)
    {:ok, _} = Supervisor.restart_child(Backend.Supervisor, Server)

    entries = Calculations.history(nil, %{subject: "test-user", roles: []})
    assert Enum.map(entries, & &1["id"]) == Enum.reverse(ids)
    assert Enum.all?(entries, &(&1["status"] == "completed"))
  end

  test "migration deletes the anonymous pre-M11 rows and makes user_id required" do
    # Roll the user_id migration back, seed a row without an owner, and replay
    # it: the anonymous row must be gone afterwards.
    _ = Ecto.Migrator.run(Repo, @migrations, :down, to: 20_261_219_020_000, log: false)

    try do
      Repo.query!("""
      INSERT INTO calculations
        (id, left_operand, right_operand, operator, result, inserted_at, status, error)
      VALUES
        (gen_random_uuid(), '1', '2', '+', '3', now(), 'completed', NULL)
      """)

      assert %{rows: [[1]]} = Repo.query!("SELECT count(*) FROM calculations")
    after
      _ = Ecto.Migrator.run(Repo, @migrations, :up, all: true, log: false)
    end

    assert %{rows: [[0]]} =
             Repo.query!("SELECT count(*) FROM calculations WHERE user_id IS NULL")

    assert %{rows: [[0]]} = Repo.query!("SELECT count(*) FROM calculations")
  end

  test "migration idempotency: a second migration run is a no-op" do
    versions = migration_versions()
    assert versions != []
    assert Ecto.Migrator.run(Repo, @migrations, :up, all: true, log: false) == []
    assert migration_versions() == versions
  end

  defp migration_versions do
    Repo.query!("SELECT version FROM schema_migrations ORDER BY version").rows
  end

  defp job(i) do
    %Job{
      id: Ecto.UUID.generate(),
      left: i,
      right: 1,
      operator: "+",
      traceparent: nil,
      user_id: "test-user"
    }
  end

  defp restore_env(app, key, nil), do: Application.delete_env(app, key)
  defp restore_env(app, key, value), do: Application.put_env(app, key, value)

  # Polls the task in short slices until it answers or the deadline passes.
  # Repeated Task.yield/2 calls are allowed; the result is the same as one
  # long wait, but the deadline is explicit and a still-running task is
  # stopped instead of leaking.
  defp await_answer(task, deadline) do
    case Task.yield(task, 100) do
      nil ->
        if System.monotonic_time(:millisecond) < deadline do
          await_answer(task, deadline)
        else
          Task.shutdown(task, :brutal_kill)
        end

      outcome ->
        outcome
    end
  end

  defp podman!(engine, args) do
    case System.cmd(engine, args, stderr_to_stdout: true) do
      {_output, 0} -> :ok
      {output, status} -> flunk("podman #{Enum.join(args, " ")} failed (#{status}): #{output}")
    end
  end

  defp ensure_running(engine, container) do
    {running, 0} =
      System.cmd(engine, ["inspect", "-f", "{{.State.Running}}", container],
        stderr_to_stdout: true
      )

    if String.trim(running) != "true" do
      podman!(engine, ["start", container])
    end
  end

  defp free_port do
    {:ok, socket} = :gen_tcp.listen(0, [:binary, active: false, reuseaddr: true])
    {:ok, port} = :inet.port(socket)
    :ok = :gen_tcp.close(socket)
    port
  end

  # An open port proves nothing: podman forwards it before the service inside
  # the container is ready, so the first connections are accepted and then
  # closed. The pool keeps reconnecting, and a checkout that waits longer
  # than queue_target is killed by DBConnection. Ask the service itself
  # instead, over TCP, until it answers.
  defp wait_for_db!(engine, container, attempts \\ 120) do
    wait_for_service!(
      engine,
      container,
      ["pg_isready", "-h", "127.0.0.1", "-U", "calculator", "-d", "calculator_dev"],
      attempts
    )
  end

  defp wait_for_mq!(engine, container, attempts \\ 120) do
    wait_for_service!(engine, container, ["redis-cli", "ping"], attempts)
  end

  defp wait_for_service!(engine, container, command, attempts) do
    case System.cmd(engine, ["exec", container | command], stderr_to_stdout: true) do
      {_output, 0} ->
        :ok

      {_output, _status} when attempts > 1 ->
        Process.sleep(500)
        wait_for_service!(engine, container, command, attempts - 1)

      {output, status} ->
        flunk("#{container} did not become ready (#{status}): #{output}")
    end
  end
end
