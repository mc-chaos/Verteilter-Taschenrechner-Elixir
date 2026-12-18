defmodule Frontend.BackendClient do
  @moduledoc """
  Client for the backend node over Erlang distribution.

  The frontend and the backend are separate BEAM nodes. This module sends a
  calculation to `Backend.Server` on the backend node with `:rpc.call/5`.

  ## Configuration

    * The backend node name is read from the `BACKEND_NODE` environment
      variable (`name@host`), then from the `:backend_node` key of the
      `:frontend` application environment, and defaults to
      `:"backend@localhost"`.
    * The distribution cookie is the cookie of the running node. The release
      launcher sets it from `RELEASE_COOKIE`; the client never reads or sets
      a cookie itself.

  The default timeout is 4500 ms so the web UI can show an answer or an error
  within the 5 s budget.
  """

  require Logger

  @default_timeout 4_500

  @doc """
  Calculates `left <operator> right` on the backend.

  Operands may be integers or strings (the form sends strings).

  ## Options

    * `:node` - the backend node (default: `backend_node/0`)
    * `:timeout` - the RPC timeout in milliseconds (default: 4500)

  Returns `{:ok, %{id: correlation_id, result: result}}` or
  `{:error, message}`.
  """
  @spec calculate(term(), term(), term(), keyword()) ::
          {:ok, %{id: String.t(), result: String.t()}} | {:error, String.t()}
  def calculate(left, right, operator, opts \\ []) do
    node = Keyword.get(opts, :node, backend_node())
    timeout = Keyword.get(opts, :timeout, @default_timeout)

    attributes = %{"rpc.system" => "erlang", "rpc.service" => "Backend.Server"}

    :otel_tracer.with_span(
      :opentelemetry.get_tracer(),
      "frontend.backend_call",
      %{attributes: attributes},
      fn span_ctx ->
        # W3C trace context for the backend node. The backend extracts it from
        # the :rpc arguments and continues the trace in its worker process.
        traceparent = :otel_propagator_text_map.inject([])

        Logger.metadata(trace_id: :otel_span.hex_trace_id(span_ctx))
        Logger.info("frontend: sending calculation to #{node}")

        result =
          :rpc.call(
            node,
            Backend.Server,
            :calculate,
            [left, right, operator, traceparent],
            timeout
          )

        log_result(result)
        normalize(result)
      end
    )
  end

  defp log_result({:ok, %{id: id}} = result) do
    Logger.metadata(correlation_id: id)
    Logger.info("frontend: calculation #{id} finished")
    result
  end

  defp log_result({:error, message}) do
    Logger.warning("frontend: calculation failed: #{message}")
    {:error, message}
  end

  defp log_result({:badrpc, reason}) do
    Logger.error("frontend: backend unreachable: #{inspect(reason)}")
    {:badrpc, reason}
  end

  defp log_result(other) do
    Logger.error("frontend: unexpected backend answer: #{inspect(other)}")
    other
  end

  defp normalize({:ok, result}), do: {:ok, result}
  defp normalize({:error, message}), do: {:error, message}
  defp normalize({:badrpc, reason}), do: {:error, "backend unreachable: #{inspect(reason)}"}
  defp normalize(other), do: {:error, "unexpected backend answer: #{inspect(other)}"}

  @doc """
  Returns the backend node used by `calculate/4`.
  """
  @spec backend_node() :: node()
  def backend_node do
    (System.get_env("BACKEND_NODE") ||
       Application.get_env(:frontend, :backend_node) ||
       "backend@localhost")
    |> to_node()
  end

  defp to_node(node) when is_atom(node), do: node
  defp to_node(name) when is_binary(name), do: String.to_atom(name)
end
