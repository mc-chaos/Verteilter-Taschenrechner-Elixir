defmodule Frontend.Trace do
  @moduledoc """
  Trace helpers for the web UI.

  The root layout embeds the ID of the current OpenTelemetry span as
  `<meta name="trace-id" content="...">`. The client script forwards it with
  later requests:

    * as the `x-trace-id` header on `fetch` requests,
    * as the `trace_id` parameter when the LiveView socket connects.

  Without an active span the value is the empty string, so a page never
  fails to render just because tracing is disabled.
  """

  @doc """
  Returns the hex trace ID of the current span, or `""`.
  """
  @spec current_trace_id() :: String.t()
  def current_trace_id do
    case :otel_tracer.current_span_ctx() do
      span_ctx when span_ctx == :undefined or span_ctx == nil -> ""
      span_ctx -> hex_trace_id(span_ctx)
    end
  end

  defp hex_trace_id(span_ctx) do
    :otel_span.hex_trace_id(span_ctx) || ""
  rescue
    # A span context from an older or partial SDK may lack fields; the page
    # must still render, so a broken context is treated as "no trace".
    _ -> ""
  end
end
