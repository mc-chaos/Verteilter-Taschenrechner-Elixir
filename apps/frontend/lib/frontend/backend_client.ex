defmodule Frontend.BackendClient do
  @moduledoc """
  Client for the backend over gRPC (ADR-0011).

  The frontend talks to the `calculator.v1.Backend` service with the
  generated stub; the backend runs the gRPC server and delegates to
  `Backend.Server`, `Backend.Validation` and `Backend.Calculations`.

  ## Configuration

    * The target is read from the `BACKEND_GRPC_HOST` and
      `BACKEND_GRPC_PORT` environment variables, then from the
      `:backend_grpc` key of the `:frontend` application environment, and
      defaults to `localhost:50051`.
    * The correlation ID travels in the `x-correlation-id` metadata and the
      W3C trace context in `traceparent`.

  The default timeout is 4500 ms so the web UI can show an answer or an error
  within the 5 s budget.
  """

  require Logger

  alias Calculator.V1.{
    Actor,
    HistoryRequest,
    JobRequest,
    ResultRequest,
    ValidateRequest
  }

  @default_timeout 4_500
  @default_host "localhost"
  @default_port 50051

  @unavailable 14
  @deadline_exceeded 4
  @invalid_argument 3
  @resource_exhausted 8
  @not_found 5

  @doc """
  Calculates `left <operator> right` on the backend.

  Operands may be integers or strings (the form sends strings).

  ## Options

    * `:host` / `:port` - the backend gRPC target (default: the configured
      target, see the module documentation)
    * `:timeout` - the gRPC timeout in milliseconds (default: 4500)

  `actor` is the authenticated caller (`%{subject: ..., roles: [...]}`) or
  `nil`; the backend stores its subject as the owner of the calculation.

  Returns `{:ok, %{id: correlation_id, result: result}}` or
  `{:error, message}`.
  """
  @spec calculate(term(), term(), term(), map() | nil, keyword()) ::
          {:ok, %{id: String.t(), result: String.t()}} | {:error, String.t()}
  def calculate(left, right, operator, actor \\ nil, opts \\ []) do
    request = %JobRequest{
      left: operand(left),
      right: operand(right),
      operator: operator(operator),
      actor: actor_message(actor)
    }

    attributes = %{"rpc.system" => "grpc", "rpc.service" => "calculator.v1.Backend"}

    :otel_tracer.with_span(
      :opentelemetry.get_tracer(),
      "frontend.backend_call",
      %{attributes: attributes},
      fn span_ctx ->
        Logger.metadata(trace_id: trace_id(span_ctx))
        Logger.info("frontend: sending calculation to the backend")

        case call(:calculate, request, opts) do
          {:ok, %Calculator.V1.JobResponse{id: id, result: result}} ->
            Logger.metadata(correlation_id: id)
            Logger.info("frontend: calculation #{id} finished")
            {:ok, %{id: id, result: result}}

          {:error, error} ->
            message = status_message(error)
            Logger.warning("frontend: calculation failed: #{message}")
            {:error, message}
        end
      end
    )
  end

  @doc """
  Validates `left <operator> right` on the backend without creating a job.

  Returns `:ok` or `{:error, message}` (the HTTP 400 path).
  """
  @spec validate(term(), term(), term(), keyword()) :: :ok | {:error, String.t()}
  def validate(left, right, operator, opts \\ []) do
    request = %ValidateRequest{
      left: operand(left),
      right: operand(right),
      operator: operator(operator)
    }

    case call(:validate, request, opts) do
      {:ok, %Calculator.V1.ValidateResponse{}} -> :ok
      {:error, error} -> {:error, status_message(error)}
    end
  end

  @doc """
  Reads one calculation row from the backend's PostgreSQL store.

  Returns `{:ok, entry}` with a plain map, `{:error, :not_found}` for an
  unknown ID, or `{:error, message}` when the backend is unreachable.
  """
  @spec result(String.t(), map() | nil, keyword()) ::
          {:ok, map()} | {:error, :not_found | String.t()}
  def result(id, actor \\ nil, opts \\ []) do
    request = %ResultRequest{id: id, actor: actor_message(actor)}

    case call(:get_result, request, opts) do
      {:ok, %Calculator.V1.ResultResponse{calculation: calculation}} ->
        {:ok, to_map(calculation, actor)}

      {:error, %GRPC.RPCError{status: @not_found}} ->
        {:error, :not_found}

      {:error, error} ->
        {:error, status_message(error)}
    end
  end

  @doc """
  Reads the newest calculations from the backend, excluding `exclude_id`.

  Returns `{:ok, entries}` or `{:error, message}`.
  """
  @spec history(String.t() | nil, map() | nil, keyword()) :: {:ok, [map()]} | {:error, String.t()}
  def history(exclude_id \\ nil, actor \\ nil, opts \\ []) do
    request = %HistoryRequest{exclude_id: exclude_id || "", actor: actor_message(actor)}

    case call(:history, request, opts) do
      {:ok, %Calculator.V1.HistoryResponse{calculations: calculations}} ->
        {:ok, Enum.map(calculations, &to_map(&1, actor))}

      {:error, error} ->
        {:error, status_message(error)}
    end
  end

  defp call(method, request, opts) do
    timeout = Keyword.get(opts, :timeout, @default_timeout)

    with {:ok, channel} <- connect(opts, timeout) do
      try do
        apply(Calculator.V1.Backend.Stub, method, [
          channel,
          request,
          [timeout: timeout, metadata: metadata()]
        ])
      after
        GRPC.Stub.disconnect(channel)
      end
    end
  end

  defp connect(opts, timeout) do
    case GRPC.Stub.connect(target(opts),
           adapter: GRPC.Client.Adapters.Mint,
           connect_timeout: timeout
         ) do
      {:ok, channel} -> {:ok, channel}
      {:error, reason} -> {:error, unreachable(reason)}
    end
  rescue
    error -> {:error, unreachable(error)}
  end

  defp target(opts) do
    config = Application.get_env(:frontend, :backend_grpc, [])

    host =
      Keyword.get(opts, :host) || config[:host] || System.get_env("BACKEND_GRPC_HOST") ||
        @default_host

    port =
      opts
      |> Keyword.get(:port, config[:port] || System.get_env("BACKEND_GRPC_PORT"))
      |> parse_port()

    "#{host}:#{port}"
  end

  defp parse_port(value) when is_integer(value) and value > 0, do: value

  defp parse_port(value) when is_binary(value) do
    case Integer.parse(value) do
      {port, ""} when port > 0 -> port
      _other -> @default_port
    end
  end

  defp parse_port(_value), do: @default_port

  defp metadata do
    base = Map.new(:otel_propagator_text_map.inject([]))

    case Keyword.get(Logger.metadata(), :correlation_id) do
      nil -> base
      id -> Map.put(base, "x-correlation-id", to_string(id))
    end
  end

  defp trace_id(span_ctx) do
    :otel_span.hex_trace_id(span_ctx)
  rescue
    _error -> nil
  end

  defp unreachable(reason), do: "backend unreachable: #{inspect(reason)}"

  defp status_message(%GRPC.RPCError{} = error) do
    case error.status do
      @unavailable -> unreachable_message(error.message)
      @deadline_exceeded -> "backend timed out after #{@default_timeout} ms"
      @invalid_argument -> error.message || "backend rejected the input"
      @resource_exhausted -> error.message || "backend is busy, try again later"
      @not_found -> error.message || "not found"
      status -> "backend failed with #{status_name(status)}: #{error.message}"
    end
  end

  defp status_message(message) when is_binary(message), do: message
  defp status_message(other), do: "backend failed: #{inspect(other)}"

  defp unreachable_message(nil), do: "backend unreachable"

  defp unreachable_message(message) do
    if String.starts_with?(message, "backend unreachable") do
      message
    else
      "backend unreachable: #{message}"
    end
  end

  defp status_name(status) when is_integer(status), do: GRPC.Status.code_name(status)
  defp status_name(status), do: inspect(status)

  defp actor_message(nil), do: nil

  defp actor_message(%Actor{} = actor), do: actor

  defp actor_message(%{subject: subject, roles: roles}) do
    if subject in [nil, ""] and roles in [nil, []] do
      nil
    else
      %Actor{subject: subject || "", roles: roles || []}
    end
  end

  defp actor_message(_actor), do: nil

  defp to_map(%Calculator.V1.Calculation{} = calculation, actor) do
    entry = %{
      "id" => calculation.id,
      "left" => calculation.left,
      "right" => calculation.right,
      "operator" => calculation.operator,
      "status" => calculation.status,
      "result" => nil_if_empty(calculation.result),
      "error" => nil_if_empty(calculation.error),
      "inserted_at" => nil_if_empty(calculation.inserted_at)
    }

    if admin?(actor) do
      Map.put(entry, "user_id", nil_if_empty(calculation.user_id))
    else
      entry
    end
  end

  defp nil_if_empty(""), do: nil
  defp nil_if_empty(value), do: value

  defp admin?(%{roles: roles}) when is_list(roles), do: "admin" in roles
  defp admin?(_actor), do: false

  defp operand(value) when is_binary(value), do: value
  defp operand(value) when is_integer(value), do: Integer.to_string(value)
  defp operand(nil), do: ""
  defp operand(value), do: to_string(value)

  defp operator(value) when is_binary(value), do: value
  defp operator(nil), do: ""
  defp operator(value), do: to_string(value)
end
