defmodule Backend.Calculator do
  @moduledoc """
  Dispatches a validated calculation to the `calc_*` service for its operator.

  The target is read from `CALC_<OP>_HOST` and `CALC_<OP>_GRPC_PORT` (default
  ports 50052-50055). Without a configured host the calculation is served
  locally by calling `CalcAdd`/`CalcSub`/`CalcMul`/`CalcDiv` directly, which
  keeps single-node tests working.
  """

  require Logger

  alias Calculator.V1.{CalculateRequest, CalculateResponse}
  alias Calculator.V1.Calculator.Stub
  alias Backend.Telemetry

  @default_timeout 4_500

  @operators %{
    "+" => %{
      key: "ADD",
      service: "calc_add",
      default_port: 50_052,
      local: &CalcAdd.add/2
    },
    "-" => %{
      key: "SUB",
      service: "calc_sub",
      default_port: 50_053,
      local: &CalcSub.subtract/2
    },
    "*" => %{
      key: "MUL",
      service: "calc_mul",
      default_port: 50_054,
      local: &CalcMul.multiply/2
    },
    "/" => %{
      key: "DIV",
      service: "calc_div",
      default_port: 50_055,
      local: &CalcDiv.divide/2
    }
  }

  @doc """
  Dispatches a calculation for an operator.

  Accepts `(left, right, operator)` or `(operator, left, right)`; options may
  carry `:id` (correlation ID) and `:traceparent`.
  """
  @spec dispatch(term(), term(), term(), keyword()) :: {:ok, String.t()} | {:error, String.t()}
  def dispatch(left, right, operator, opts \\ [])

  def dispatch(operator, left, right, opts) when operator in ["+", "-", "*", "/"] do
    do_dispatch(operator, left, right, opts)
  end

  def dispatch(left, right, operator, opts) when operator in ["+", "-", "*", "/"] do
    do_dispatch(operator, left, right, opts)
  end

  def dispatch(_left, _right, _operator, _opts) do
    {:error, "operator must be one of +, -, *, /"}
  end

  @doc "Dispatches a `Backend.Job`."
  @spec dispatch(Backend.Job.t(), keyword()) :: {:ok, String.t()} | {:error, String.t()}
  def dispatch(%Backend.Job{} = job, opts \\ []) do
    opts = Keyword.merge([id: job.id, traceparent: job.traceparent], opts)
    dispatch(job.operator, job.left, job.right, opts)
  end

  @doc "Default timeout in milliseconds for a remote dispatch."
  @spec timeout() :: pos_integer()
  def timeout, do: @default_timeout

  defp do_dispatch(operator, left, right, opts) do
    opts = normalize_opts(opts)
    config = Map.fetch!(@operators, operator)
    host = env("CALC_#{config.key}_HOST")

    if host in [nil, ""] do
      local_dispatch(config.local, left, right)
    else
      port = env_int("CALC_#{config.key}_GRPC_PORT", config.default_port)
      target = "#{host}:#{port}"
      do_remote_dispatch(config, target, operator, left, right, opts)
    end
  end

  defp local_dispatch(fun, left, right) do
    with {:ok, left} <- to_integer(left),
         {:ok, right} <- to_integer(right) do
      {:ok, left |> fun.(right) |> Integer.to_string()}
    end
  rescue
    error ->
      Logger.warning("Local calculation failed: #{Exception.message(error)}")
      {:error, "could not calculate"}
  catch
    kind, reason ->
      Logger.warning("Local calculation failed: #{inspect({kind, reason})}")
      {:error, "could not calculate"}
  end

  defp do_remote_dispatch(config, target, operator, left, right, opts) do
    id = opts[:id] || Logger.metadata()[:correlation_id] || Ecto.UUID.generate()
    opts = Keyword.put(opts, :id, id)
    metadata = build_metadata(id, opts[:traceparent])

    request = %CalculateRequest{
      id: id,
      left: operand_string(left),
      right: operand_string(right),
      operator: operator
    }

    response =
      case GRPC.Stub.connect(target, adapter: GRPC.Client.Adapters.Mint) do
        {:ok, channel} ->
          try do
            Stub.calculate(channel, request,
              timeout: opts[:timeout] || @default_timeout,
              metadata: metadata
            )
          after
            GRPC.Stub.disconnect(channel)
          end

        {:error, reason} ->
          {:error, {:connect, reason}}
      end

    handle_response(response, config.service, target, opts)
  rescue
    error ->
      log_dispatch_failure(config.service, target, opts, Exception.message(error))
      {:error, "could not reach #{config.service}"}
  catch
    kind, reason ->
      log_dispatch_failure(config.service, target, opts, inspect({kind, reason}))
      {:error, "could not reach #{config.service}"}
  end

  defp handle_response(
         {:ok, %CalculateResponse{status: "completed", result: result}},
         _service,
         _target,
         _opts
       ) do
    {:ok, result}
  end

  defp handle_response(
         {:ok, %CalculateResponse{status: "failed", error: error}},
         service,
         target,
         opts
       ) do
    if validation_error?(error) do
      {:error, error}
    else
      log_dispatch_failure(service, target, opts, to_text(error))
      {:error, "could not calculate on #{service}"}
    end
  end

  defp handle_response({:ok, %CalculateResponse{error: error}}, service, target, opts)
       when error not in [nil, ""] do
    log_dispatch_failure(service, target, opts, to_text(error))
    {:error, "could not calculate on #{service}"}
  end

  defp handle_response({:ok, %CalculateResponse{}}, service, target, opts) do
    log_dispatch_failure(service, target, opts, "empty response")
    {:error, "could not calculate on #{service}"}
  end

  defp handle_response({:error, {:connect, reason}}, service, target, opts) do
    log_dispatch_failure(service, target, opts, format_reason(reason))
    {:error, "could not reach #{service}"}
  end

  defp handle_response({:error, reason}, service, target, opts) do
    log_dispatch_failure(service, target, opts, format_reason(reason))
    {:error, "could not reach #{service}"}
  end

  defp handle_response(other, service, target, opts) do
    log_dispatch_failure(service, target, opts, inspect(other))
    {:error, "could not reach #{service}"}
  end

  defp validation_error?(message) when is_binary(message) do
    String.starts_with?(message, "left must") or
      String.starts_with?(message, "right must") or
      String.starts_with?(message, "operator must")
  end

  defp validation_error?(_message), do: false

  defp log_dispatch_failure(service, target, opts, detail) do
    Logger.warning(
      "Calculation dispatch to #{service} at #{target} failed: #{detail}",
      correlation_id: opts[:id],
      trace_id: Telemetry.trace_id(opts[:traceparent])
    )
  end

  defp to_text(nil), do: ""
  defp to_text(value) when is_binary(value), do: value
  defp to_text(value), do: inspect(value)

  defp normalize_opts(opts) when is_list(opts), do: opts
  defp normalize_opts(nil), do: []
  defp normalize_opts(value) when is_binary(value), do: [id: value]
  defp normalize_opts(_value), do: []

  defp build_metadata(id, traceparent) do
    base = %{"x-correlation-id" => to_string(id)}

    case traceparent do
      value when is_binary(value) and value != "" ->
        Map.put(base, "traceparent", value)

      _ ->
        base
    end
  end

  defp operand_string(value) when is_binary(value), do: value
  defp operand_string(value) when is_integer(value), do: Integer.to_string(value)

  defp to_integer(value) when is_integer(value), do: {:ok, value}

  defp to_integer(value) when is_binary(value) do
    case Integer.parse(value) do
      {integer, ""} -> {:ok, integer}
      _ -> {:error, "could not calculate: invalid operand"}
    end
  end

  defp to_integer(_value), do: {:error, "could not calculate: invalid operand"}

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

  defp format_reason(%GRPC.RPCError{message: message, status: status}) do
    "#{message} (status #{status})"
  end

  defp format_reason(reason) when is_binary(reason), do: reason
  defp format_reason(reason), do: inspect(reason)
end
