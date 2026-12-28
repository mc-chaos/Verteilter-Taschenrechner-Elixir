defmodule Frontend.ApiControllerTest do
  @moduledoc """
  HTTP/JSON API through `Frontend.Endpoint`: health, submit (202), validation
  (400), result (200/404), history (newest-first, limit 10, exclude, per
  user) and backend failure mapping (503).

  The tests use the real backend gRPC server, PostgreSQL and Redis started in
  this umbrella test node.
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Plug.Conn, only: [put_req_header: 3]

  import Frontend.AuthTestHelper
  import Frontend.BackendTestHelper

  alias Backend.{Calculation, Calculations, Repo}

  @endpoint Frontend.Endpoint
  @moduletag timeout: 20_000
  @uuid_v4 ~r/\A[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/

  setup do
    use_local_backend()
    reset_stores()
    :ok
  end

  describe "GET /api/health" do
    test "answers 200 with status ok without a session" do
      conn = json_conn() |> get("/api/health")

      assert conn.status == 200
      assert json_response(conn, 200) == %{"status" => "ok"}
    end
  end

  describe "POST /api/calculate" do
    test "returns 202 with a UUIDv4 correlation ID and persists the completed result" do
      conn = post_calculation(%{"left" => "2", "right" => "3", "operator" => "+"})
      body = json_response(conn, 202)
      id = body["id"]

      assert body == %{"id" => id, "status" => "accepted"}
      assert id =~ @uuid_v4

      row = Repo.get!(Calculation, id)
      assert row.left_operand == "2"
      assert row.right_operand == "3"
      assert row.operator == "+"
      assert row.status == "completed"
      assert row.result == "5"
      assert row.error == nil
      assert row.user_id == subject()

      assert row_count() == 1
      assert %{"correlation_id" => ^id, "result" => "5"} = stream_entry(id)
    end

    test "supports negative operands, truncating division and a zero result" do
      cases = [
        {"-4", "2", "+", "-2"},
        {"7", "2", "/", "3"},
        {"-7", "2", "/", "-3"},
        {"3", "3", "-", "0"}
      ]

      for {left, right, operator, expected} <- cases do
        id =
          json_response(
            post_calculation(%{"left" => left, "right" => right, "operator" => operator}),
            202
          )["id"]

        entry =
          json_response(json_authenticated_conn() |> get("/api/results/#{id}"), 200)

        assert entry["id"] == id
        assert entry["status"] == "completed"
        assert entry["result"] == expected
        assert entry["error"] == nil
      end
    end

    test "accepts operands with exactly 100 digits" do
      left = String.duplicate("9", 100)

      id =
        json_response(
          post_calculation(%{"left" => left, "right" => "1", "operator" => "+"}),
          202
        )["id"]

      entry = json_response(json_authenticated_conn() |> get("/api/results/#{id}"), 200)
      assert entry["result"] == "1" <> String.duplicate("0", 100)
    end

    test "rejects invalid input with 400 naming the offending field and stores nothing" do
      cases = [
        {%{"left" => "abc", "right" => "3", "operator" => "+"}, "left must be an integer"},
        {%{"left" => "2", "right" => "1.5", "operator" => "+"}, "right must be an integer"},
        {%{"left" => "0", "right" => "3", "operator" => "+"}, "left must not be zero"},
        {%{"left" => "2", "right" => "0", "operator" => "+"}, "right must not be zero"},
        {%{"left" => "2", "right" => "0", "operator" => "/"}, "right must not be zero"},
        {%{"left" => "2", "right" => "3", "operator" => "%"},
         "operator must be one of +, -, *, /"},
        {%{"left" => String.duplicate("9", 101), "right" => "3", "operator" => "+"},
         "left must have at most 100 digits"},
        {%{"left" => "3", "right" => String.duplicate("9", 101), "operator" => "+"},
         "right must have at most 100 digits"}
      ]

      for {params, message} <- cases do
        conn = post_calculation(params)
        assert json_response(conn, 400) == %{"error" => message}
      end

      assert row_count() == 0
      assert stream_entries() == []
    end

    test "rejects positional overloading where left is an operator and operator is not" do
      conn = post_calculation(%{"left" => "+", "right" => "2", "operator" => "3"})

      assert conn.status == 400
      body = json_response(conn, 400)
      assert body["error"] in ["operator must be one of +, -, *, /", "left must be an integer"]
      assert row_count() == 0
      assert stream_entries() == []
    end

    test "rejects non-string JSON operands and operator with 400 and stores nothing" do
      cases = [
        %{"left" => "2", "right" => "3", "operator" => %{}},
        %{"left" => [], "right" => "3", "operator" => "+"}
      ]

      for params <- cases do
        conn = post_calculation(params)
        assert conn.status == 400
        body = json_response(conn, 400)
        assert is_binary(body["error"]) and body["error"] != ""
      end

      assert row_count() == 0
      assert stream_entries() == []
    end
  end

  describe "GET /api/results/:id" do
    test "returns a pending row with its status and null result" do
      row = accepted_row!(user_id: subject())

      body =
        json_response(json_authenticated_conn() |> get("/api/results/#{row.id}"), 200)

      assert body["id"] == row.id
      assert body["left"] == "2"
      assert body["right"] == "3"
      assert body["operator"] == "+"
      assert body["status"] == "pending"
      assert body["result"] == nil
      assert body["error"] == nil
      assert is_binary(body["inserted_at"])
    end

    test "returns a completed row with result and the documented fields" do
      row = accepted_row!(left: "6", right: "7", operator: "*", user_id: subject())
      {:ok, _completed} = Calculations.complete(row.id, "42")

      body =
        json_response(json_authenticated_conn() |> get("/api/results/#{row.id}"), 200)

      assert body["id"] == row.id
      assert body["status"] == "completed"
      assert body["result"] == "42"
      assert body["error"] == nil

      assert Map.keys(body) |> Enum.sort() ==
               ["error", "id", "inserted_at", "left", "operator", "result", "right", "status"]

      assert {:ok, %DateTime{}, _offset} = DateTime.from_iso8601(body["inserted_at"])
    end

    test "returns a failed row with its error message and null result" do
      row = accepted_row!(user_id: subject())
      {:ok, _failed} = Calculations.fail(row.id, "calculation failed")

      body =
        json_response(json_authenticated_conn() |> get("/api/results/#{row.id}"), 200)

      assert body["id"] == row.id
      assert body["status"] == "failed"
      assert body["result"] == nil
      assert body["error"] == "calculation failed"
    end

    test "returns 404 for an unknown and a malformed ID" do
      unknown = Ecto.UUID.generate()

      assert json_response(json_authenticated_conn() |> get("/api/results/#{unknown}"), 404) ==
               %{"error" => "calculation not found"}

      assert json_response(json_authenticated_conn() |> get("/api/results/not-a-uuid"), 404) ==
               %{"error" => "calculation not found"}
    end

    test "returns 404 for another user's calculation and 200 for its owner" do
      id = accepted_row!(user_id: "alice").id

      forbidden =
        json_authenticated_conn(subject: "bob", roles: ["user"])
        |> get("/api/results/#{id}")

      assert json_response(forbidden, 404) == %{"error" => "calculation not found"}

      owner =
        json_authenticated_conn(subject: "alice", roles: ["user"])
        |> get("/api/results/#{id}")

      assert json_response(owner, 200)["id"] == id
    end
  end

  describe "GET /api/history" do
    test "returns the newest 10 entries for the authenticated user and excludes ?id=" do
      base = ~U[2026-01-01 00:00:00Z]

      mine =
        for i <- 1..12 do
          row = accepted_row!(left: "#{i}", right: "1", operator: "+", user_id: subject())
          {:ok, _completed} = Calculations.complete(row.id, Integer.to_string(i + 1))
          set_inserted_at!(row.id, DateTime.add(base, i, :second))
          row.id
        end

      newest_first = Enum.reverse(mine)

      other =
        for i <- 1..3 do
          row = accepted_row!(left: "100", right: "1", operator: "+", user_id: "other-user")
          {:ok, _completed} = Calculations.complete(row.id, "101")
          set_inserted_at!(row.id, DateTime.add(base, 100 + i, :second))
          row.id
        end

      entries = json_response(json_authenticated_conn() |> get("/api/history"), 200)

      assert Enum.map(entries, & &1["id"]) == Enum.take(newest_first, 10)
      assert hd(entries)["left"] == "12"
      assert Enum.all?(entries, &(&1["status"] == "completed"))
      assert Enum.all?(entries, &(&1["id"] in mine))
      refute Enum.any?(entries, &(&1["id"] in other))

      excluded = hd(newest_first)

      entries_without =
        json_response(
          json_authenticated_conn() |> get("/api/history?id=#{excluded}"),
          200
        )

      assert Enum.map(entries_without, & &1["id"]) ==
               newest_first |> tl() |> Enum.take(10)

      refute excluded in Enum.map(entries_without, & &1["id"])
    end

    test "filters by the authenticated user and lets an admin see every row" do
      alice = accepted_row!(user_id: "alice").id
      bob = accepted_row!(user_id: "bob").id

      alice_entries =
        json_response(
          json_authenticated_conn(subject: "alice", roles: ["user"]) |> get("/api/history"),
          200
        )

      assert Enum.map(alice_entries, & &1["id"]) == [alice]

      bob_entries =
        json_response(
          json_authenticated_conn(subject: "bob", roles: ["user"]) |> get("/api/history"),
          200
        )

      assert Enum.map(bob_entries, & &1["id"]) == [bob]

      admin_entries =
        json_response(
          json_authenticated_conn(subject: "admin", roles: ["admin"]) |> get("/api/history"),
          200
        )

      assert Enum.sort(Enum.map(admin_entries, & &1["id"])) == Enum.sort([alice, bob])
      assert Enum.all?(admin_entries, &(not Map.has_key?(&1, "user_id")))
    end

    test "handles map and list query parameters without a server error" do
      for query <- ["id[a]=b", "id[]=a"] do
        conn = json_authenticated_conn() |> get("/api/history?#{query}")

        assert conn.status in [200, 400]

        if conn.status == 400 do
          body = json_response(conn, 400)
          assert is_binary(body["error"]) and body["error"] != ""
        else
          assert is_list(json_response(conn, 200))
        end
      end
    end
  end

  describe "backend failures" do
    test "maps an unreachable backend to 503 for calculate, result and history" do
      use_unreachable_backend()
      id = Ecto.UUID.generate()

      calculate_error =
        json_response(
          post_calculation(%{"left" => "2", "right" => "3", "operator" => "+"}),
          503
        )

      assert calculate_error["error"] =~ "backend unreachable"

      result_error =
        json_response(json_authenticated_conn() |> get("/api/results/#{id}"), 503)

      assert result_error["error"] =~ "backend unreachable"

      history_error =
        json_response(json_authenticated_conn() |> get("/api/history"), 503)

      assert history_error["error"] =~ "backend unreachable"

      assert row_count() == 0
    end

    test "maps the backend busy answer to 503" do
      start_supervised!(
        {GRPC.Server.Supervisor,
         endpoint: Frontend.StubBackend.Endpoint, port: 0, start_server: true}
      )

      port = :ranch.get_port(inspect(Frontend.StubBackend.Endpoint))
      use_backend_target(port)

      conn = post_calculation(%{"left" => "2", "right" => "3", "operator" => "+"})

      assert json_response(conn, 503) == %{"error" => "backend is busy, try again later"}
      assert row_count() == 0
    end

    test "sanitizes internal failure details while keeping validation messages exact" do
      validation = post_calculation(%{"left" => "0", "right" => "3", "operator" => "+"})
      assert json_response(validation, 400) == %{"error" => "left must not be zero"}

      unreachable_port = closed_port()
      port_text = Integer.to_string(unreachable_port)

      conn =
        with_env(
          %{"CALC_ADD_HOST" => "127.0.0.1", "CALC_ADD_GRPC_PORT" => port_text},
          fn -> post_calculation(%{"left" => "2", "right" => "3", "operator" => "+"}) end
        )

      assert conn.status == 503
      body = json_response(conn, 503)
      assert map_size(body) == 1
      error = body["error"]
      assert is_binary(error) and error != ""

      normalized = String.downcase(error)

      for token <- [
            "calc_add",
            "calc-add",
            "127.0.0.1",
            ":#{port_text}",
            port_text,
            "grpc",
            "rpcerror",
            "mint",
            "exception",
            "changeset",
            "ecto",
            "connection refused",
            "econnrefused",
            "stacktrace"
          ] do
        refute String.contains?(normalized, token),
               "expected a generic error without #{inspect(token)}, got: #{inspect(error)}"
      end
    end
  end

  defp with_env(vars, fun) do
    previous = Map.new(vars, fn {key, _value} -> {key, System.get_env(key)} end)

    Enum.each(vars, fn {key, value} -> System.put_env(key, value) end)

    try do
      fun.()
    after
      Enum.each(previous, fn
        {key, nil} -> System.delete_env(key)
        {key, value} -> System.put_env(key, value)
      end)
    end
  end

  defp post_calculation(params) do
    json_authenticated_conn_with_csrf()
    |> put_req_header("content-type", "application/json")
    |> post("/api/calculate", Jason.encode!(params))
  end
end
