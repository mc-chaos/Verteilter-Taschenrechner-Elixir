defmodule Backend.Telemetry do
  @moduledoc """
  Small OpenTelemetry helpers for the backend.

  The backend is the middle of the trace: it receives the W3C `traceparent`
  from the frontend over `:rpc`, continues that trace in the worker process
  and lets the called `calc_*` application start child spans.
  """

  @doc """
  Starts a span as a child of the given trace context carrier.

  `carrier` is the list of `{key, value}` pairs produced by
  `:otel_propagator_text_map.inject/1` on the caller side (or `nil` when the
  caller sent no context). The extracted context is detached afterwards.
  """
  @spec with_span_from([{String.t(), String.t()}] | nil, String.t(), map(), (term() -> term())) ::
          term()
  def with_span_from(carrier, name, attributes, fun) do
    attached = extract(carrier)

    try do
      :otel_tracer.with_span(:opentelemetry.get_tracer(), name, %{attributes: attributes}, fun)
    after
      if attached, do: :otel_ctx.detach(attached)
    end
  end

  @doc """
  Injects the current trace context into a text-map carrier.
  """
  @spec inject() :: [{String.t(), String.t()}]
  def inject, do: :otel_propagator_text_map.inject([])

  @doc """
  Returns the hex trace ID of a span context, or `nil`.
  """
  @spec trace_id(term()) :: String.t() | nil
  def trace_id(span_ctx) when span_ctx != nil and span_ctx != :undefined do
    :otel_span.hex_trace_id(span_ctx)
  end

  def trace_id(_span_ctx), do: nil

  defp extract(nil), do: nil
  defp extract([]), do: nil
  defp extract(carrier) when is_list(carrier), do: :otel_propagator_text_map.extract(carrier)
end
