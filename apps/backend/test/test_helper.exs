defmodule Backend.TestSupport do
  @moduledoc false

  import Ecto.Query

  alias Backend.{Calculation, Calculations, RedisConnection, Repo}

  @stream "calculations:results"

  @doc "Removes every row from the calculations table."
  def reset_database do
    Repo.query!("TRUNCATE TABLE calculations")
    :ok
  end

  @doc "Deletes the results stream so a test starts with an empty channel."
  def clear_stream do
    case RedisConnection.command(["DEL", @stream]) do
      {:ok, _count} ->
        :ok

      {:error, reason} ->
        raise "could not clear Redis stream #{@stream}: #{inspect(reason)}"
    end
  end

  @doc "Inserts a pending row through the public API and returns it."
  def accepted_row!(attrs \\ %{}) do
    attrs =
      Map.merge(
        %{left: "2", right: "3", operator: "+", user_id: "user-a"},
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

  @doc "Loads the Ecto schema row, including columns omitted from the API map."
  def fetch_schema!(id), do: Repo.get!(Calculation, id)

  @doc "Counts all rows in the calculations table."
  def row_count do
    Repo.aggregate(Calculation, :count, :id)
  end

  @doc "Returns all entries of the results stream as `{entry_id, fields}`."
  def stream_entries do
    case RedisConnection.command(["XRANGE", @stream, "-", "+"]) do
      {:ok, entries} ->
        Enum.map(entries, fn [entry_id, fields] ->
          pairs = Enum.chunk_every(fields, 2)
          {entry_id, Map.new(pairs, fn [key, value] -> {key, value} end)}
        end)

      {:error, reason} ->
        raise "could not read Redis stream #{@stream}: #{inspect(reason)}"
    end
  end

  @doc "Returns the stream entry for a correlation ID, or nil."
  def stream_entry(id) do
    Enum.find(stream_entries(), fn {_entry_id, fields} ->
      fields["correlation_id"] == id
    end)
  end

  @doc "Runs a function with environment variables set and restores them afterwards."
  def with_env(vars, fun) when is_map(vars) and is_function(fun, 0) do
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
end

ExUnit.start()

# Backend.Application skips Repo and RedisConnection in test env, so the test
# helper starts them explicitly.
for {module, fun} <- [{Backend.Repo, :start_link}, {Backend.RedisConnection, :start_link}] do
  unless Process.whereis(module) do
    case apply(module, fun, []) do
      {:ok, _pid} ->
        :ok

      {:error, {:already_started, _pid}} ->
        :ok

      other ->
        raise "could not start #{inspect(module)}: #{inspect(other)}"
    end
  end
end

Ecto.Adapters.SQL.Sandbox.mode(Backend.Repo, :auto)

case Backend.Repo.query("SELECT to_regclass('public.calculations')") do
  {:ok, %{rows: [[nil]]}} ->
    raise "calculations table is missing; run mix ecto.create -r Backend.Repo and " <>
            "mix ecto.migrate -r Backend.Repo with MIX_ENV=test"

  {:ok, _result} ->
    :ok

  {:error, reason} ->
    raise "could not check the test database schema: #{inspect(reason)}"
end
