defmodule Backend.Calculator do
  @moduledoc """
  Dispatches a validated job to the `calc_*` service for its operator.

  Each operator is served by its own gRPC service (`calc_add`, `calc_sub`,
  `calc_mul`, `calc_div`). The address is read at runtime from the
  environment variables `CALC_ADD_HOST`/`CALC_ADD_GRPC_PORT`,
  `CALC_SUB_HOST`/`CALC_SUB_GRPC_PORT`, `CALC_MUL_HOST`/`CALC_MUL_GRPC_PORT`
  and `CALC_DIV_HOST`/`CALC_DIV_GRPC_PORT` (or the `:calc_grpc` application
  environment). The defaults are the compose service names and the ports
  50052-50055.

  Without a configured host the matching `calc_*` application is called in
  the local node. That keeps unit tests and single-node development working
  without any network setup.

  The gRPC call carries the correlation ID in the `x-correlation-id`
  metadata and the current W3C trace context in `traceparent`. Failures are
  mapped to the documented error contract (ADR-0006), never to a crash.
  """

  @timeout 4_500
  @unavailable 14
  @deadline_exceeded 4
  @invalid_argument 3
  @resource_exhausted 8

  @operations %{
    "+" => %{
      name: "add",
      local: {CalcAdd, :add},
      host: "CALC_ADD_HOST",
      port: "CALC_ADD_GRPC_PORT",
      default_host: "calc-add",
      default_port: 50052
    },
    "-" => %{
      name: "sub",
      local: {CalcSub, :subtract},
      host: "CALC_SUB_HOST",
      port: "CALC_SUB_GRPC_PORT",
      default_host: "calc-sub",
      default_port: 50053
    },
    "*" => %{
      name: "mul",
      local: {CalcMul, :multiply},
      host: "CALC_MUL_HOST",
      port: "CALC_MUL_GRPC_PORT",
      default_host: "calc-mul",
      default_port: 50054
    },
    "/" => %{
      name: "div",
      local: {CalcDiv, :divide},
      host: "CALC_DIV_HOST",
      port: "CALC_DIV_GRPC_PORT",
      default_host: "calc-div",
      default_port: 50055
    }
  }

  @doc """
  Calculates `left <operator> right` for a validated operator.

  Returns `{:ok, result}` or `{:error, message}`.
  """
  @spec dispatch(String.t(), integer(), integer()) ::
          {:ok, integer()} | {:error, String.t()}
  def dispatch(operator, left, right) do
    case Map.fetch(@operations, operator) do
      {:ok, operation} ->
        case target(operation) do
          :local -> local(operation, left, right)
          {:grpc, host, port} -> grpc(operator, operation, host, port, left, right)
        end

      :error ->
        {:error, "unsupported operator: #{operator}"}
    end
  end

  defp local(%{local: {module, function}}, left, right) do
    {:ok, apply(module, function, [left, right])}
  rescue
    error -> {:error, Exception.message(error)}
  end

  # A host switches the operation to gRPC. A port alone enables gRPC with the
  # operation's default host. Without both the local implementation runs.
  defp target(operation) do
    configured = Application.get_env(:backend, :calc_grpc, %{})
    host = Map.get(configured, operation.host) || System.get_env(operation.host)
    port = Map.get(configured, operation.port) || System.get_env(operation.port)

    cond do
      host in [nil, "", "local", :local] and port in [nil, ""] ->
        :local

      true ->
        host =
          if host in [nil, "", "local", :local], do: operation.default_host, else: to_string(host)

        {:grpc, host, parse_port(port, operation.default_port)}
    end
  end

  defp parse_port(nil, default), do: default
  defp parse_port("", default), do: default

  defp parse_port(value, _default) when is_integer(value) and value > 0, do: value

  defp parse_port(value, default) when is_binary(value) do
    case Integer.parse(value) do
      {port, ""} when port > 0 -> port
      _ -> default
    end
  end

  defp parse_port(_value, default), do: default

  defp grpc(operator, operation, host, port, left, right) do
    request = %Calculator.V1.CalculateRequest{
      left: Integer.to_string(left),
      right: Integer.to_string(right),
      operator: operator
    }

    with {:ok, channel} <- connect(operation, host, port) do
      try do
        case Calculator.V1.Calculator.Stub.calculate(channel, request,
               timeout: @timeout,
               metadata: metadata()
             ) do
          {:ok, %Calculator.V1.CalculateResponse{result: result}} ->
            parse_result(result)

          {:error, error} ->
            {:error, status_message(operation, error)}
        end
      after
        GRPC.Stub.disconnect(channel)
      end
    end
  end

  defp connect(operation, host, port) do
    case GRPC.Stub.connect("#{host}:#{port}",
           adapter: GRPC.Client.Adapters.Mint,
           connect_timeout: @timeout
         ) do
      {:ok, channel} ->
        {:ok, channel}

      {:error, reason} ->
        {:error, "calc service #{operation.name} unreachable: #{inspect(reason)}"}
    end
  rescue
    error ->
      {:error, "calc service #{operation.name} unreachable: #{Exception.message(error)}"}
  end

  defp parse_result(result) do
    case Integer.parse(String.trim(result)) do
      {integer, ""} -> {:ok, integer}
      _ -> {:error, "calc service returned an invalid result: #{inspect(result)}"}
    end
  end

  defp status_message(operation, %GRPC.RPCError{} = error) do
    name = operation.name
    status = error.status

    case status do
      @unavailable -> "calc service #{name} unreachable"
      @deadline_exceeded -> "calc service #{name} timed out after #{@timeout} ms"
      @invalid_argument -> error.message || "calc service #{name} rejected the input"
      @resource_exhausted -> "calc service #{name} is busy, try again later"
      _ -> "calc service #{name} failed with #{status_name(status)}: #{error.message}"
    end
  end

  defp status_message(operation, other) do
    "calc service #{operation.name} failed: #{inspect(other)}"
  end

  defp status_name(status) when is_integer(status), do: GRPC.Status.code_name(status)
  defp status_name(status), do: inspect(status)

  # The correlation ID is set by the worker as Logger metadata; the trace
  # context is read from the current OpenTelemetry context.
  defp metadata do
    base =
      case Keyword.get(Logger.metadata(), :correlation_id) do
        nil -> %{}
        id -> %{"x-correlation-id" => to_string(id)}
      end

    case List.keyfind(Backend.Telemetry.inject(), "traceparent", 0) do
      {"traceparent", value} -> Map.put(base, "traceparent", value)
      nil -> base
    end
  end
end
