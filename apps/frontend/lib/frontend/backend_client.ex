defmodule Frontend.BackendClient do
  @moduledoc """
  gRPC client for `calculator.v1.Backend` (`Calculate`, `Validate`,
  `GetResult`, `History`).

  Calls the backend on `BACKEND_GRPC_HOST`/`BACKEND_GRPC_PORT` (default
  `localhost:50051`) with a default timeout of 4500 ms. Each call runs in an
  OTel span named `frontend.backend_call`, carries the correlation ID in the
  `x-correlation-id` metadata and forwards the W3C `traceparent`.
  """

  require Logger
  require OpenTelemetry.Tracer, as: Tracer

  alias Calculator.V1.{
    CalculateRequest,
    CalculateResponse,
    Calculation,
    GetResultRequest,
    HistoryRequest,
    HistoryResponse,
    ValidateRequest,
    ValidateResponse
  }

  alias Calculator.V1.Backend.Stub
  alias Frontend.{Trace, UUID}

  @default_host "localhost"
  @default_port 50_051
  @default_timeout 4_500

  @doc "Backend target `host:port` from runtime configuration."
  @spec target() :: String.t()
  def target do
    host = config_value(:host) || env("BACKEND_GRPC_HOST") || @default_host
    port = config_value(:port) || env_int("BACKEND_GRPC_PORT", @default_port)
    "#{host}:#{port}"
  end

  @doc "Call timeout in milliseconds (default 4500)."
  @spec timeout() :: pos_integer()
  def timeout do
    case config_value(:timeout) do
      value when is_integer(value) and value > 0 -> value
      _ -> env_int("BACKEND_GRPC_TIMEOUT_MS", @default_timeout)
    end
  end

  @doc """
  Submits a calculation.

  Returns `{:ok, %{id: id, result: result}}` (plus `:status` when pending) or
  `{:error, message}`. The actor's verified subject is forwarded as
  `user_id`.
  """
  @spec calculate(term(), term(), term(), keyword() | map()) ::
          {:ok, %{id: String.t(), result: String.t() | nil, status: String.t()}}
          | {:error, String.t()}
  def calculate(left, right, operator, opts \\ []) do
    opts = normalize_opts(opts)
    correlation_id = correlation_id(opts)

    request = %CalculateRequest{
      id: to_text(correlation_id),
      left: to_text(left),
      right: to_text(right),
      operator: to_text(operator),
      user_id: to_text(opts[:user_id])
    }

    call_opts = Keyword.put(opts, :correlation_id, correlation_id)

    with_span("Calculate", correlation_id, fn ->
      case call_stub(:calculate, request, call_opts) do
        {:ok, %CalculateResponse{status: "completed", id: id, result: result}} ->
          {:ok, %{id: to_text(id), result: result, status: "completed"}}

        {:ok, %CalculateResponse{status: "failed", error: error}} ->
          {:error, non_empty(error) || "could not calculate"}

        {:ok, %CalculateResponse{id: id, result: result, status: status}} ->
          {:ok, %{id: to_text(id), result: non_empty(result), status: to_text(status)}}

        {:error, message} ->
          {:error, message}
      end
    end)
  end

  @doc """
  Validates a calculation through the backend's `Validate` RPC.

  Returns `{:ok, :valid}` or `{:error, message}`.
  """
  @spec validate(term(), term(), term(), keyword() | map()) ::
          {:ok, :valid} | {:error, String.t()}
  def validate(left, right, operator, opts \\ []) do
    opts = normalize_opts(opts)

    request = %ValidateRequest{
      left: to_text(left),
      right: to_text(right),
      operator: to_text(operator)
    }

    with_span("Validate", correlation_id(opts), fn ->
      case call_stub(:validate, request, opts) do
        {:ok, %ValidateResponse{valid: true}} ->
          {:ok, :valid}

        {:ok, %ValidateResponse{valid: false, error: error}} ->
          {:error, non_empty(error) || "invalid input"}

        {:error, message} ->
          {:error, message}
      end
    end)
  end

  @doc """
  Fetches one persisted calculation by its correlation ID.

  Returns `{:ok, row}` with the API row fields, `{:error, :not_found}` for an
  unknown or malformed ID, or `{:error, message}` when the backend cannot be
  reached.
  """
  @spec result(String.t(), keyword() | map()) ::
          {:ok, map()} | {:error, :not_found} | {:error, String.t()}
  def result(id, opts \\ []) do
    opts = normalize_opts(opts)
    id_text = to_text(id)

    request = %GetResultRequest{
      id: id_text,
      user_id: to_text(opts[:user_id])
    }

    call_opts = Keyword.put(opts, :correlation_id, id_text)

    with_span("GetResult", id_text, fn ->
      case call_stub(:get_result, request, call_opts) do
        {:ok, %Calculation{id: ""}} ->
          {:error, :not_found}

        {:ok, %Calculation{id: nil}} ->
          {:error, :not_found}

        {:ok, %Calculation{} = calculation} ->
          {:ok, row_to_map(calculation)}

        {:error, message} ->
          {:error, message}
      end
    end)
  end

  defp do_fetch_recent(opts) do
    opts = normalize_opts(opts)
    opts = normalize_recent_opts(opts)

    request = %HistoryRequest{
      user_id: to_text(opts[:user_id]),
      exclude_id: to_text(opts[:exclude_id]),
      limit: opts[:limit]
    }

    method = "History"

    with_span(method, correlation_id(opts), fn ->
      case call_stub(:history, request, opts) do
        {:ok, %HistoryResponse{calculations: calculations}} ->
          {:ok, Enum.map(calculations || [], &row_to_map/1)}

        {:error, message} ->
          {:error, message}
      end
    end)
  end

  defp call_stub(method, request, opts) do
    metadata = metadata(opts)

    call_opts = [
      timeout: opts[:timeout] || timeout(),
      metadata: metadata
    ]

    case GRPC.Stub.connect(target(), adapter: GRPC.Client.Adapters.Mint) do
      {:ok, channel} ->
        try do
          case apply(Stub, method, [channel, request, call_opts]) do
            {:ok, response} -> {:ok, response}
            {:error, reason} -> {:error, grpc_error(reason, opts)}
            other -> {:error, grpc_error(other, opts)}
          end
        rescue
          error -> {:error, grpc_error(Exception.message(error), opts)}
        catch
          kind, reason -> {:error, grpc_error({kind, reason}, opts)}
        after
          GRPC.Stub.disconnect(channel)
        end

      {:error, reason} ->
        {:error, grpc_error(reason, opts)}
    end
  rescue
    error -> {:error, grpc_error(Exception.message(error), opts)}
  catch
    kind, reason -> {:error, grpc_error({kind, reason}, opts)}
  end

  defp with_span(method, correlation_id, fun) do
    attrs = %{
      rpc_service: "calculator.v1.Backend",
      rpc_method: method,
      correlation_id: correlation_id
    }

    Tracer.with_span "frontend.backend_call", %{attributes: attrs} do
      fun.()
    end
  rescue
    error ->
      {:error, grpc_error(Exception.message(error), correlation_id: correlation_id)}
  catch
    kind, reason ->
      {:error, grpc_error({kind, reason}, correlation_id: correlation_id)}
  end

  defp metadata(opts) do
    base = %{"x-correlation-id" => correlation_id(opts)}

    case opts[:traceparent] || Trace.current_traceparent() do
      traceparent when is_binary(traceparent) and traceparent != "" ->
        Map.put(base, "traceparent", traceparent)

      _ ->
        base
    end
  end

  defp correlation_id(opts) do
    opts[:correlation_id] || opts[:id] || Logger.metadata()[:correlation_id] || UUID.generate()
  end

  defp normalize_recent_opts(opts) do
    limit = opts[:limit]

    opts
    |> Keyword.put(:user_id, opts[:user_id] || "")
    |> Keyword.put(:exclude_id, opts[:exclude_id] || opts[:exclude] || opts[:id] || "")
    |> Keyword.put(:limit, if(is_integer(limit) and limit > 0, do: limit, else: 10))
  end

  defp normalize_opts(opts) when is_list(opts), do: opts
  defp normalize_opts(opts) when is_map(opts), do: Map.to_list(opts)
  defp normalize_opts(nil), do: []
  defp normalize_opts(_other), do: []

  defp row_to_map(%Calculation{} = calculation) do
    %{
      "id" => to_text(calculation.id),
      "left" => to_text(calculation.left),
      "right" => to_text(calculation.right),
      "operator" => to_text(calculation.operator),
      "status" => to_text(calculation.status),
      "result" => non_empty(calculation.result),
      "error" => non_empty(calculation.error),
      "inserted_at" => non_empty(calculation.inserted_at)
    }
  end

  defp grpc_error(reason, opts) do
    Logger.warning(
      "Frontend backend call failed: #{format_reason(reason)}",
      correlation_id: opts[:correlation_id] || opts[:id],
      trace_id: Frontend.Trace.current_trace_id()
    )

    "backend unreachable"
  end

  defp format_reason(%GRPC.RPCError{message: message, status: status}) do
    if non_empty(message), do: "#{message} (status #{status})", else: "status #{status}"
  end

  defp format_reason(reason) when is_binary(reason), do: reason
  defp format_reason(reason), do: inspect(reason)

  defp config do
    case Application.get_env(:frontend, :backend_client, []) do
      map when is_map(map) -> Map.to_list(map)
      list when is_list(list) -> list
      _ -> []
    end
  end

  defp config_value(key) do
    case config() |> Keyword.get(key) do
      nil -> nil
      value when is_binary(value) and value == "" -> nil
      value -> value
    end
  end

  defp non_empty(nil), do: nil
  defp non_empty(""), do: nil
  defp non_empty(value) when is_binary(value), do: value
  defp non_empty(value) when is_integer(value) or is_float(value), do: to_string(value)
  defp non_empty(_value), do: nil

  defp to_text(nil), do: ""
  defp to_text(value) when is_binary(value), do: value
  defp to_text(value) when is_integer(value) or is_float(value), do: to_string(value)
  defp to_text(_value), do: ""

  defp env(name) do
    case System.get_env(name) do
      nil -> nil
      "" -> nil
      value -> value
    end
  end

  defp env_int(name, default) do
    case env(name) do
      nil ->
        default

      value ->
        case Integer.parse(value) do
          {integer, ""} when integer > 0 -> integer
          _ -> default
        end
    end
  end

  @doc "Fetches the recent rows (default 10, newest first)."
  def history(user_id_or_opts \\ [])

  def history(user_id_or_opts) when is_binary(user_id_or_opts) or is_nil(user_id_or_opts) do
    do_fetch_recent(user_id: user_id_or_opts)
  end

  def history(opts) when is_list(opts) or is_map(opts) do
    do_fetch_recent(opts)
  end

  def history(user_id, opts) when is_list(opts) or is_map(opts) do
    Keyword.put(normalize_opts(opts), :user_id, user_id)
    |> do_fetch_recent()
  end
end
