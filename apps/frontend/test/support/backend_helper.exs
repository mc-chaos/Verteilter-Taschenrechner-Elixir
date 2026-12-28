defmodule Frontend.BackendTestHelper do
  @moduledoc """
  Points `Frontend.BackendClient` at a backend target and resets the stores.

  The backend gRPC server, the calc services and `Backend.Server` are started
  by the umbrella test node. `Backend.Repo` and `Backend.RedisConnection` are
  started in `test_helper.exs`.
  """

  import Ecto.Query

  alias Backend.{Calculation, Calculations, RedisConnection, Repo}

  @stream "calculations:results"

  def stream, do: @stream

  @doc "Targets the real backend gRPC server running in this test node."
  def use_local_backend do
    port = :ranch.get_port("Backend.Grpc.BackendServer")
    use_backend_target(port)
  end

  @doc "Targets a port nobody listens on so the connection fails."
  def use_unreachable_backend do
    use_backend_target(closed_port(), timeout: 500)
  end

  @doc "Targets an arbitrary backend gRPC port for this test."
  def use_backend_target(port, overrides \\ []) do
    previous = Application.get_env(:frontend, :backend_client)
    current = normalize_config(previous)

    config =
      current
      |> Keyword.merge(host: "127.0.0.1", port: port, timeout: 4_000)
      |> Keyword.merge(overrides)

    Application.put_env(:frontend, :backend_client, config)

    ExUnit.Callbacks.on_exit(fn -> restore_config(previous) end)

    :ok
  end

  @doc "Closes a listening socket and returns its port."
  def closed_port do
    {:ok, socket} = :gen_tcp.listen(0, [:binary, active: false])
    {:ok, port} = :inet.port(socket)
    :ok = :gen_tcp.close(socket)
    port
  end

  @doc "Empties the calculations table and the results stream."
  def reset_stores do
    Repo.query!("TRUNCATE TABLE calculations")

    case RedisConnection.command(["DEL", @stream]) do
      {:ok, _count} ->
        :ok

      {:error, reason} ->
        raise "could not clear Redis stream #{@stream}: #{inspect(reason)}"
    end
  end

  @doc "Inserts a pending row through the public persistence API."
  def accepted_row!(attrs \\ %{}) do
    attrs =
      Map.merge(
        %{left: "2", right: "3", operator: "+", user_id: "test-user"},
        Map.new(attrs)
      )

    {:ok, row} = Calculations.accept(attrs)
    row
  end

  @doc "Rewrites inserted_at so history ordering is deterministic."
  def set_inserted_at!(id, %DateTime{} = inserted_at) do
    {1, _rows} =
      Repo.update_all(
        from(c in Calculation, where: c.id == ^id),
        set: [inserted_at: inserted_at]
      )

    :ok
  end

  @doc "Counts all rows in the calculations table."
  def row_count do
    Repo.aggregate(Calculation, :count, :id)
  end

  @doc "Loads the Ecto schema row including columns omitted from the API map."
  def fetch_schema!(id), do: Repo.get!(Calculation, id)

  @doc "Returns all entries of the results stream as `{entry_id, fields}`."
  def stream_entries do
    {:ok, entries} = RedisConnection.command(["XRANGE", @stream, "-", "+"])

    Enum.map(entries, fn [entry_id, fields] ->
      pairs = Enum.chunk_every(fields, 2)
      {entry_id, Map.new(pairs, fn [key, value] -> {key, value} end)}
    end)
  end

  @doc "Returns the stream fields for a correlation ID, or nil."
  def stream_entry(id) do
    Enum.find_value(stream_entries(), fn {_entry_id, fields} ->
      if fields["correlation_id"] == id, do: fields
    end)
  end

  defp normalize_config(nil), do: []
  defp normalize_config(map) when is_map(map), do: Map.to_list(map)
  defp normalize_config(list) when is_list(list), do: list
  defp normalize_config(_other), do: []

  defp restore_config(nil), do: Application.delete_env(:frontend, :backend_client)

  defp restore_config(value), do: Application.put_env(:frontend, :backend_client, value)
end
