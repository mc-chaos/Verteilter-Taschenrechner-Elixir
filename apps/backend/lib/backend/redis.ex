defmodule Backend.Redis do
  @moduledoc """
  Publishes completed results to the Redis Stream `calculations:results`.

  Entries are appended with `XADD ... MAXLEN ~ 10000` and carry
  `correlation_id`, `left_operand`, `right_operand`, `operator` and `result`.
  The stream is transport only: the row is committed in PostgreSQL before
  `publish/2` is called, so trimming only drops results never consumed.
  """

  alias Backend.{Calculation, Job}

  @stream "calculations:results"
  @max_length 10_000

  @doc "Name of the Redis Stream."
  def stream, do: @stream

  @doc "Approximate maximum stream length."
  def max_length, do: @max_length

  @doc """
  Appends a completed result to the stream.

  Accepts a `Backend.Job`, a `Backend.Calculation` or a map with the row
  fields. Returns `{:ok, entry_id}` or `{:error, reason}`.
  """
  @spec publish(Job.t() | Calculation.t() | map(), integer() | String.t()) ::
          {:ok, String.t()} | {:error, term()}
  def publish(entry, result) when is_binary(entry) do
    publish(%{id: entry}, result)
  end

  def publish(entry, result) do
    fields = [
      "correlation_id",
      field(entry, [:id, :correlation_id]) || "",
      "left_operand",
      operand_field(entry, :left_operand, :left),
      "right_operand",
      operand_field(entry, :right_operand, :right),
      "operator",
      field(entry, [:operator]) || "",
      "result",
      to_text(result || field(entry, [:result]))
    ]

    Backend.RedisConnection.command([
      "XADD",
      @stream,
      "MAXLEN",
      "~",
      Integer.to_string(@max_length),
      "*" | fields
    ])
  end

  defp operand_field(entry, long_key, short_key) do
    to_text(field(entry, [long_key, short_key]))
  end

  defp field(entry, keys) when is_map(entry) do
    Enum.find_value(keys, fn key ->
      case Map.fetch(entry, key) do
        {:ok, nil} -> nil
        {:ok, value} -> value
        :error -> Map.get(entry, to_string(key))
      end
    end)
  end

  defp field(_entry, _keys), do: nil

  defp to_text(nil), do: ""
  defp to_text(value) when is_binary(value), do: value
  defp to_text(value) when is_integer(value), do: Integer.to_string(value)
  defp to_text(value), do: to_string(value)
end
