defmodule Backend.Telemetry do
  @moduledoc """
  Helpers for the W3C trace context (`traceparent`) and correlation metadata.

  `inject/1` and `extract/1` build and read the `traceparent` metadata for
  gRPC calls; `trace_id/1` extracts the trace ID for logging. The correlation
  ID is kept in Logger metadata.
  """

  @traceparent_key "traceparent"
  @correlation_key "x-correlation-id"
  @traceparent_format ~r/\A([0-9a-f]{2})-([0-9a-f]{32})-([0-9a-f]{16})-([0-9a-f]{2})\z/

  @doc "Alias for `inject/1`."
  @spec inject_traceparent(String.t() | nil) :: map()
  def inject_traceparent(traceparent), do: inject(traceparent)

  @doc "Alias for `extract/1`."
  @spec extract_traceparent(map() | keyword() | nil) :: String.t() | nil
  def extract_traceparent(headers), do: extract(headers)

  @doc "Injects a `traceparent` into a metadata header map."
  @spec inject(String.t() | nil) :: map()
  def inject(nil), do: %{}
  def inject(""), do: %{}

  def inject(traceparent) when is_binary(traceparent) do
    %{@traceparent_key => traceparent}
  end

  @doc "Merges a `traceparent` into an existing metadata map or keyword list."
  @spec inject(map() | keyword(), String.t() | nil) :: map() | keyword()
  def inject(headers, nil), do: headers
  def inject(headers, ""), do: headers

  def inject(headers, traceparent) when is_binary(traceparent) and is_map(headers) do
    Map.put(headers, @traceparent_key, traceparent)
  end

  def inject(headers, traceparent) when is_binary(traceparent) and is_list(headers) do
    rest = Enum.reject(headers, fn {key, _value} -> to_string(key) == @traceparent_key end)
    [{@traceparent_key, traceparent} | rest]
  end

  @doc "Extracts the `traceparent` value from metadata headers."
  @spec extract(map() | keyword() | nil) :: String.t() | nil
  def extract(nil), do: nil

  def extract(headers) when is_map(headers) or is_list(headers) do
    Enum.find_value(headers, fn {key, value} ->
      if key |> to_string() |> String.downcase() == @traceparent_key and is_binary(value) and
           value != "" do
        value
      end
    end)
  end

  @doc "Extracts the correlation ID from metadata headers."
  @spec extract_correlation_id(map() | keyword() | nil) :: String.t() | nil
  def extract_correlation_id(nil), do: nil

  def extract_correlation_id(headers) when is_map(headers) or is_list(headers) do
    Enum.find_value(headers, fn {key, value} ->
      if key |> to_string() |> String.downcase() == @correlation_key and is_binary(value) and
           value != "" do
        value
      end
    end)
  end

  @doc "Returns the trace ID from a W3C `traceparent`, or nil when malformed."
  @spec trace_id(String.t() | nil) :: String.t() | nil
  def trace_id(traceparent) when is_binary(traceparent) do
    case Regex.run(@traceparent_format, traceparent) do
      [_, _version, trace_id, _span_id, _flags] -> trace_id
      _ -> nil
    end
  end

  def trace_id(_), do: nil

  @doc "Attaches the correlation ID and trace ID to Logger metadata."
  @spec put_logger_metadata(String.t() | nil, String.t() | nil) :: :ok
  def put_logger_metadata(correlation_id, traceparent \\ nil) do
    metadata =
      []
      |> maybe_metadata(:correlation_id, correlation_id)
      |> maybe_metadata(:trace_id, trace_id(traceparent))

    Logger.metadata(metadata)
    :ok
  end

  defp maybe_metadata(metadata, _key, nil), do: metadata
  defp maybe_metadata(metadata, _key, ""), do: metadata
  defp maybe_metadata(metadata, key, value), do: [{key, value} | metadata]
end
