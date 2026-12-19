defmodule Frontend.CalculatorLiveTest do
  @moduledoc """
  End-to-end integration test of the M1 calculation path.

  The LiveView form goes through `Frontend.BackendClient` into the real
  `Backend.Server` and `CalcAdd` (no stub), is persisted by `Backend.Repo`
  into PostgreSQL and published to the Redis stream. It needs a running
  PostgreSQL and Redis; the test database must be migrated first:

      MIX_ENV=test mix ecto.create -r Backend.Repo
      MIX_ENV=test mix ecto.migrate -r Backend.Repo
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest

  import Frontend.AuthTestHelper, only: [authenticated_conn: 0]

  alias Backend.{Calculation, RedisConnection, Repo}

  @endpoint Frontend.Endpoint
  @stream "calculations:results"

  setup do
    # In production the frontend reaches the backend over Erlang
    # distribution. In this test both run in one BEAM node, so the RPC is
    # addressed to the local node and still executes the real backend code.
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

  test "the form calculates 2 + 3 end-to-end and keeps exactly one history entry" do
    {:ok, view, _html} = live(authenticated_conn(), "/")

    html =
      view
      |> element("form[phx-submit='calculate']")
      |> render_submit(%{"left" => "2", "operator" => "+", "right" => "3"})

    # The LiveView shows the result computed by Backend.Server and CalcAdd.
    assert html =~ "Result: 5"
    refute html =~ "Error:"
    assert has_element?(view, "#result", "5")

    # History is a query over the calculations table: exactly one row.
    assert Repo.aggregate(Calculation, :count, :id) == 1
    assert [calculation] = Repo.all(Calculation)
    assert calculation.left_operand == "2"
    assert calculation.right_operand == "3"
    assert calculation.operator == "+"
    assert calculation.result == "5"

    # The result was published to the Redis stream after the insert.
    assert {:ok, [entry]} = Redix.command(RedisConnection, ["XRANGE", @stream, "-", "+"])
    assert [_id, fields] = entry
    published = fields |> Enum.chunk_every(2) |> Map.new(fn [key, value] -> {key, value} end)
    assert published["correlation_id"] == calculation.id
    assert published["result"] == "5"
  end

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
         name: RedisConnection,
         host: redis[:host] || "localhost",
         port: redis[:port] || 6379}
      )
    end
  end

  defp reset_stores do
    Ecto.Adapters.SQL.query!(Repo, "TRUNCATE TABLE calculations", [])
    Redix.command!(RedisConnection, ["DEL", @stream])
  end
end
