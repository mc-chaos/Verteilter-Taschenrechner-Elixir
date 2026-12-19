defmodule Frontend.ApiFailureTest do
  @moduledoc """
  Acceptance tests of the API under failure and restart.

  Covers the API contract for an unavailable backend or database (a 503 with
  a clear error, no hang) and FR-017: history is read from PostgreSQL and is
  still served after the backend restarted.
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Plug.Conn, only: [put_req_header: 3]

  import Frontend.AuthTestHelper

  alias Backend.{Calculations, Job, RedisConnection, Repo}

  @endpoint Frontend.Endpoint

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
    Ecto.Adapters.SQL.query!(Repo, "TRUNCATE TABLE calculations", [])

    :ok
  end

  test "POST /api/calculate returns 503 with a clear error when the database is unavailable" do
    supervisor = Process.whereis(Backend.Supervisor)
    stop_supervised!(Repo)

    conn = post_calculation(%{"left" => "2", "operator" => "+", "right" => "3"})
    body = json_response(conn, 503)

    assert body["error"] =~ "backend unreachable"

    # The backend server is restarted by its supervisor, not lost.
    assert Process.whereis(Backend.Server) != nil
    assert Process.whereis(Backend.Supervisor) == supervisor

    start_repo()

    assert %{"status" => "accepted"} =
             json_response(
               post_calculation(%{"left" => "2", "operator" => "+", "right" => "3"}),
               202
             )
  end

  test "GET /api/history returns 503 with a clear error when the backend is unreachable" do
    Application.put_env(:frontend, :backend_node, :nobody@localhost)

    body = json_response(get_json("/api/history"), 503)
    assert body["error"] =~ "backend unreachable"
  end

  test "GET /api/history still serves the history from PostgreSQL after a restart" do
    ids =
      for i <- 1..3 do
        job =
          struct(Job,
            id: Ecto.UUID.generate(),
            left: i,
            right: 1,
            operator: "+",
            traceparent: nil,
            user_id: subject()
          )

        {:ok, _} = Calculations.accept(job)
        {:ok, _} = Calculations.complete(job.id, i)
        job.id
      end

    Supervisor.terminate_child(Backend.Supervisor, Backend.Server)
    stop_supervised!(Repo)

    start_supervised!(Repo)
    {:ok, _} = Supervisor.restart_child(Backend.Supervisor, Backend.Server)

    entries = json_response(get_json("/api/history"), 200)

    assert Enum.map(entries, & &1["id"]) == Enum.reverse(ids)
    assert Enum.all?(entries, &(&1["status"] == "completed"))
  end

  defp get_json(path, params \\ %{}) do
    json_conn() |> get(path, params)
  end

  defp post_calculation(params) do
    json_authenticated_conn_with_csrf()
    |> put_req_header("content-type", "application/json")
    |> post("/api/calculate", Jason.encode!(params))
  end

  defp json_conn, do: json_authenticated_conn()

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

  defp restore_env(System, key, nil), do: System.delete_env(key)
  defp restore_env(System, key, value), do: System.put_env(key, value)

  defp restore_env(app, key, nil), do: Application.delete_env(app, key)
  defp restore_env(app, key, value), do: Application.put_env(app, key, value)
end
