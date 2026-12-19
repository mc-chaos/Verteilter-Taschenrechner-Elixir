defmodule Frontend.FrMatrixAcceptanceTest do
  @moduledoc """
  Acceptance matrix for the functional requirements of docs/SPECS.md that had
  no dedicated test: FR-002 to FR-008, FR-013, FR-014 and FR-017.

  Every test is named after its requirement and goes through the HTTP/JSON API
  of the frontend, which calls the real `Backend.Server` on this node (Erlang
  distribution addressed to `node()`), persists into PostgreSQL and publishes
  to Redis. It needs a running PostgreSQL and Redis:

      MIX_HOME=.tools/mix mix test apps/frontend/test/frontend/fr_matrix_acceptance_test.exs

  | FR | Behaviour | Test |
  |----|-----------|------|
  | FR-002 | Subtraction returns the exact difference | "FR-002 ..." |
  | FR-003 | Multiplication returns the exact product | "FR-003 ..." |
  | FR-004 | Division truncates toward zero | "FR-004 ..." |
  | FR-005 | Negative operands are accepted | "FR-005 ..." |
  | FR-006 | A zero operand is invalid, including a divisor | "FR-006 ..." |
  | FR-007 | More than 100 digits is rejected | "FR-007 ..." (HTTP) and `Backend.FrMatrixTest` (property) |
  | FR-008 | A zero result is valid and a success | "FR-008 ..." |
  | FR-013 | Health endpoint reports service health | "FR-013 ..." |
  | FR-014 | A retry with the same ID returns the same result, one row | "FR-014 ..." |
  | FR-017 | History survives a restart (read from PostgreSQL) | "FR-017 ..." |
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
      restore_env(:frontend, :backend_node, previous_node)
      restore_env(System, "BACKEND_NODE", previous_env_node)
    end)

    start_repo()
    start_redis()
    reset_stores()

    :ok
  end

  describe "arithmetic requirements" do
    test "FR-002 subtraction returns the exact difference" do
      entry = calculate("10", "-", "4")
      assert entry["status"] == "completed"
      assert entry["result"] == "6"

      # Arbitrary precision at the 100-digit operand boundary.
      big = Integer.pow(10, 99)
      assert calculate(Integer.to_string(big), "-", "1")["result"] == Integer.to_string(big - 1)
    end

    test "FR-003 multiplication returns the exact product" do
      entry = calculate("6", "*", "7")
      assert entry["status"] == "completed"
      assert entry["result"] == "42"

      big = Integer.pow(10, 99)
      product = big * big

      assert calculate(Integer.to_string(big), "*", Integer.to_string(big))["result"] ==
               Integer.to_string(product)
    end

    test "FR-004 division truncates toward zero: 7 / 2 returns 3" do
      assert calculate("7", "/", "2")["result"] == "3"
      assert calculate("-7", "/", "2")["result"] == "-3"
      assert calculate("7", "/", "-2")["result"] == "-3"
    end

    test "FR-005 negative operands: -4 + 2 returns -2" do
      entry = calculate("-4", "+", "2")
      assert entry["status"] == "completed"
      assert entry["result"] == "-2"
      assert entry["left"] == "-4"
    end

    test "FR-006 a zero operand is rejected, including as divisor" do
      assert post_error(%{"left" => "0", "operator" => "+", "right" => "1"}) ==
               "left operand must not be zero"

      assert post_error(%{"left" => "1", "operator" => "+", "right" => "0"}) ==
               "right operand must not be zero"

      assert post_error(%{"left" => "1", "operator" => "/", "right" => "0"}) ==
               "division by zero is not allowed"

      assert Repo.aggregate(Calculation, :count, :id) == 0
    end

    test "FR-007 an operand with more than 100 digits is rejected over HTTP" do
      over_limit = "1" <> String.duplicate("0", 100)

      assert post_error(%{"left" => over_limit, "operator" => "+", "right" => "1"}) ==
               "left operand must have at most 100 digits"

      assert Repo.aggregate(Calculation, :count, :id) == 0

      at_limit = "1" <> String.duplicate("0", 99)
      assert calculate(at_limit, "+", "1")["status"] == "completed"
    end

    test "FR-008 a zero result is valid and a success: 3 - 3 returns 0" do
      entry = calculate("3", "-", "3")
      assert entry["status"] == "completed"
      assert entry["result"] == "0"
      assert entry["error"] == nil
    end
  end

  describe "service requirements" do
    test "FR-013 GET /api/health reports the service health without authentication" do
      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> get("/api/health")

      assert conn.status == 200
      assert json_response(conn, 200) == %{"status" => "ok"}
    end

    test "FR-014 a retry with the same correlation ID returns the same result, one row" do
      id =
        post_calculation(%{"left" => "2", "operator" => "+", "right" => "3"})
        |> json_response(202)
        |> Map.fetch!("id")

      first = json_response(get_json("/api/results/#{id}"), 200)
      retry = json_response(get_json("/api/results/#{id}"), 200)

      assert retry == first
      assert first["result"] == "5"
      assert Repo.aggregate(Calculation, :count, :id) == 1

      # The correlation ID is the idempotency key: a repeated accept of the
      # same job cannot insert a second row. The primary key rejects it (the
      # insert raises because the changeset declares no unique constraint),
      # which is why FR-014 is documented as partial: there is no retry path.
      duplicate = %Job{
        id: id,
        left: 2,
        right: 3,
        operator: "+",
        traceparent: nil,
        user_id: subject()
      }

      assert_raise Ecto.ConstraintError, fn -> Calculations.accept(duplicate) end
      assert Repo.aggregate(Calculation, :count, :id) == 1
    end

    test "FR-017 history survives a restart because it is read from PostgreSQL" do
      ids =
        for i <- 1..3 do
          job = %Job{
            id: Ecto.UUID.generate(),
            left: i,
            right: 1,
            operator: "+",
            traceparent: nil,
            user_id: subject()
          }

          {:ok, _} = Calculations.accept(job)
          {:ok, _} = Calculations.complete(job.id, i)
          job.id
        end

      # Nothing is in the stream: history can only come from PostgreSQL.
      assert {:ok, []} == Redix.command(RedisConnection, ["XRANGE", @stream, "-", "+"])

      Supervisor.terminate_child(Backend.Supervisor, Backend.Server)
      stop_supervised!(Repo)

      start_supervised!(Repo)
      {:ok, _} = Supervisor.restart_child(Backend.Supervisor, Backend.Server)

      entries = json_response(get_json("/api/history"), 200)
      assert Enum.map(entries, & &1["id"]) == Enum.reverse(ids)
      assert Enum.all?(entries, &(&1["status"] == "completed"))
    end
  end

  # Submits a calculation and returns the persisted result row.
  defp calculate(left, operator, right) do
    post_calculation(%{"left" => left, "operator" => operator, "right" => right})
    |> json_response(202)
    |> Map.fetch!("id")
    |> then(&json_response(get_json("/api/results/#{&1}"), 200))
  end

  # Submits an invalid calculation and returns the documented 400 message.
  defp post_error(params) do
    post_calculation(params)
    |> json_response(400)
    |> Map.fetch!("error")
  end

  defp get_json(path, params \\ %{}), do: json_conn() |> get(path, params)

  defp post_calculation(params) do
    json_authenticated_conn_with_csrf()
    |> put_req_header("content-type", "application/json")
    |> post("/api/calculate", Jason.encode!(params))
  end

  defp json_conn, do: json_authenticated_conn()

  defp start_repo do
    if Process.whereis(Repo) == nil, do: start_supervised!(Repo)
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

  defp restore_env(System, key, nil), do: System.delete_env(key)
  defp restore_env(System, key, value), do: System.put_env(key, value)
  defp restore_env(app, key, nil), do: Application.delete_env(app, key)
  defp restore_env(app, key, value), do: Application.put_env(app, key, value)
end
