defmodule Frontend.ApiControllerAcceptanceTest do
  @moduledoc """
  Acceptance tests of the M5 service layer over the HTTP/JSON API.

  The frontend calls the real `Backend.Server` on this node (Erlang
  distribution addressed to `node()`), which persists into PostgreSQL and
  publishes to Redis. It needs a running PostgreSQL and Redis; the test
  database is created and migrated by `scripts/acceptance.sh` conventions.

  Decisions under test: the result comes from the backend, the result
  endpoint reads PostgreSQL, and failed rows keep their status and error.
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Plug.Conn, only: [put_req_header: 3]

  import Frontend.AuthTestHelper

  alias Backend.{Calculation, Calculations, Job, RedisConnection, Repo}

  @endpoint Frontend.Endpoint
  @stream "calculations:results"

  setup do
    previous_node = Application.get_env(:frontend, :backend_node)
    previous_env_node = System.get_env("BACKEND_NODE")

    Application.put_env(:frontend, :backend_node, node())
    System.delete_env("BACKEND_NODE")

    on_exit(fn ->
      if previous_node do
        Application.put_env(:frontend, :backend_node, previous_node)
      else
        Application.delete_env(:frontend, :backend_node)
      end

      if previous_env_node, do: System.put_env("BACKEND_NODE", previous_env_node)
    end)

    start_repo()
    start_redis()
    reset_stores()

    :ok
  end

  test "POST /api/calculate returns 202 with a UUID and GET /api/results/:id reads the completed row" do
    conn = post_calculation(%{"left" => "2", "operator" => "+", "right" => "3"})
    body = json_response(conn, 202)

    id = body["id"]
    assert body["status"] == "accepted"
    assert {:ok, _uuid} = Ecto.UUID.cast(id)

    # Exactly one row per accepted job, keyed by the returned correlation ID.
    assert Repo.aggregate(Calculation, :count, :id) == 1
    assert [row] = Repo.all(Calculation)
    assert row.id == id

    entry = json_response(get_json("/api/results/#{id}"), 200)
    assert entry["id"] == id
    assert entry["status"] == "completed"
    assert entry["result"] == "5"
    assert entry["left"] == "2"
    assert entry["right"] == "3"
    assert entry["operator"] == "+"
    assert entry["error"] == nil

    # The read endpoint never duplicates the row.
    assert Repo.aggregate(Calculation, :count, :id) == 1
  end

  test "POST /api/calculate rejects invalid input with 400 and stores nothing" do
    conn = post_calculation(%{"left" => "abc", "operator" => "+", "right" => "3"})
    body = json_response(conn, 400)

    assert body["error"] == "left operand must be an integer"
    assert Repo.aggregate(Calculation, :count, :id) == 0
    assert {:ok, []} == Redix.command(RedisConnection, ["XRANGE", @stream, "-", "+"])
  end

  test "a request beyond the bounded pool is answered with 503" do
    previous =
      {Application.get_env(:backend, :max_workers), Application.get_env(:backend, :max_pending)}

    on_exit(fn -> restore_server(previous) end)
    restart_server(1, 1)

    # Block the only worker on the Redis publish so the pool stays full while
    # the concurrent requests arrive. Two jobs fit (one running, one pending).
    :ok = :sys.suspend(RedisConnection)

    tasks =
      try do
        tasks =
          for _ <- 1..3 do
            Task.async(fn ->
              post_calculation(%{"left" => "1", "operator" => "+", "right" => "1"})
            end)
          end

        Process.sleep(300)
        tasks
      after
        :sys.resume(RedisConnection)
      end

    statuses = tasks |> Enum.map(&Task.await(&1, 10_000)) |> Enum.map(& &1.status)
    assert Enum.sort(statuses) == [202, 202, 503]

    # Only the two accepted jobs left a row behind; the rejected one did not.
    assert Repo.aggregate(Calculation, :count, :id) == 2
  end

  test "GET /api/history returns the last 10 newest-first and excludes the given id" do
    ids =
      for i <- 1..12 do
        body =
          json_response(
            post_calculation(%{"left" => "#{i}", "operator" => "+", "right" => "1"}),
            202
          )

        body["id"]
      end

    newest_first = Enum.reverse(ids)

    entries = json_response(get_json("/api/history"), 200)
    assert Enum.map(entries, & &1["id"]) == Enum.take(newest_first, 10)
    assert hd(entries)["result"] == "13"
    assert Enum.all?(entries, &(&1["status"] == "completed"))

    # The current job is not part of the list; the window is filled with the
    # next 10 rows.
    query = "/api/history?id=#{hd(newest_first)}"
    without_current = json_response(get_json(query), 200)
    assert Enum.map(without_current, & &1["id"]) == newest_first |> tl() |> Enum.take(10)
    refute hd(newest_first) in Enum.map(without_current, & &1["id"])
  end

  test "GET /api/results/:id returns 404 for an unknown and a malformed UUID" do
    unknown = Ecto.UUID.generate()

    assert %{"error" => "calculation not found"} =
             json_response(get_json("/api/results/#{unknown}"), 404)

    assert %{"error" => "calculation not found"} =
             json_response(get_json("/api/results/not-a-uuid"), 404)
  end

  test "GET /api/results/:id exposes the persisted status and error of a failed job" do
    job = %Job{
      id: Ecto.UUID.generate(),
      left: 1,
      right: 1,
      operator: "+",
      traceparent: nil,
      user_id: subject()
    }

    {:ok, _calculation} = Calculations.accept(job)
    {:ok, _calculation} = Calculations.fail(job.id, "calculation failed")

    entry = json_response(get_json("/api/results/#{job.id}"), 200)
    assert entry["id"] == job.id
    assert entry["status"] == "failed"
    assert entry["error"] == "calculation failed"
    assert entry["result"] == nil
  end

  describe "per-user history" do
    test "a user sees only their own rows" do
      mine = accepted_job("alice")
      theirs = accepted_job("bob")

      entries =
        json_response(get(json_authenticated_conn(subject: "alice"), "/api/history"), 200)

      assert Enum.map(entries, & &1["id"]) == [mine]

      assert json_response(
               get(json_authenticated_conn(subject: "alice"), "/api/results/#{mine}"),
               200
             )["id"] == mine

      assert %{"error" => "calculation not found"} =
               json_response(
                 get(json_authenticated_conn(subject: "alice"), "/api/results/#{theirs}"),
                 404
               )
    end

    test "an admin sees every row and the owner in the JSON" do
      alice = accepted_job("alice")
      bob = accepted_job("bob")

      entries =
        json_response(get(json_authenticated_conn(roles: ["admin"]), "/api/history"), 200)

      assert Enum.sort(Enum.map(entries, & &1["id"])) == Enum.sort([alice, bob])
      assert Map.new(entries, &{&1["id"], &1["user_id"]}) == %{alice => "alice", bob => "bob"}

      [entry] =
        json_response(get(json_authenticated_conn(subject: "alice"), "/api/history"), 200)

      refute Map.has_key?(entry, "user_id")
    end

    test "the API rejects a missing or forged session subject" do
      missing = get(json_authenticated_conn(subject: nil), "/api/history")
      assert missing.status == 401
      assert json_response(missing, 401) == %{"error" => "authentication required"}

      forged =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("cookie", "_frontend_key=forged")
        |> get("/api/history")

      assert forged.status == 401
      assert json_response(forged, 401) == %{"error" => "authentication required"}
    end

    test "a client-supplied user_id cannot override the session subject" do
      conn =
        post_calculation(%{
          "left" => "2",
          "operator" => "+",
          "right" => "3",
          "user_id" => "victim"
        })

      body = json_response(conn, 202)
      assert Repo.get!(Calculation, body["id"]).user_id == subject()
    end
  end

  defp accepted_job(user_id) do
    job = %Job{
      id: Ecto.UUID.generate(),
      left: 2,
      right: 3,
      operator: "+",
      traceparent: nil,
      user_id: user_id
    }

    {:ok, _calculation} = Calculations.accept(job)
    {:ok, _calculation} = Calculations.complete(job.id, 5)
    job.id
  end

  defp get_json(path, params \\ %{}) do
    json_conn() |> get(path, params)
  end

  defp json_conn do
    json_authenticated_conn()
  end

  # State-changing requests need the CSRF token of the authenticated session.
  defp post_calculation(params) do
    json_authenticated_conn_with_csrf()
    |> put_req_header("content-type", "application/json")
    |> post("/api/calculate", Jason.encode!(params))
  end

  defp restart_server(max_workers, max_pending) do
    Supervisor.terminate_child(Backend.Supervisor, Backend.Server)
    Application.put_env(:backend, :max_workers, max_workers)
    Application.put_env(:backend, :max_pending, max_pending)
    {:ok, _pid} = Supervisor.restart_child(Backend.Supervisor, Backend.Server)
  end

  defp restore_server({max_workers, max_pending}) do
    if Process.whereis(Backend.Server) do
      Supervisor.terminate_child(Backend.Supervisor, Backend.Server)
    end

    put_optional_env(:max_workers, max_workers)
    put_optional_env(:max_pending, max_pending)
    Supervisor.restart_child(Backend.Supervisor, Backend.Server)
  end

  defp put_optional_env(_key, nil), do: :ok
  defp put_optional_env(key, value), do: Application.put_env(:backend, key, value)

  defp start_repo do
    if Process.whereis(Repo) == nil do
      start_supervised!(Repo)
    end
  end

  defp start_redis do
    if Process.whereis(RedisConnection) == nil do
      redis = Application.get_env(:backend, :redis, [])

      start_supervised!(
        {Redix,
         name: RedisConnection, host: redis[:host] || "localhost", port: redis[:port] || 6379}
      )
    end
  end

  defp reset_stores do
    Ecto.Adapters.SQL.query!(Repo, "TRUNCATE TABLE calculations", [])
    Redix.command!(RedisConnection, ["DEL", @stream])
  end
end
