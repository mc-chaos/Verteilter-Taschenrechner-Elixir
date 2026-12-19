defmodule Frontend.TracePlug do
  @moduledoc """
  Starts one server span per web request.

  The span is attached to the request process while the endpoint and the
  router render the page, so `Frontend.Trace.current_trace_id/0` can read it
  from the root layout. The span is ended in a `register_before_send`
  callback; a crashed request lets the process take its context with it.
  """

  @behaviour Plug

  @doc false
  @impl true
  def init(opts), do: opts

  @doc """
  Starts a server span for the request and assigns its trace ID to `conn`.

  The span is ended by a `register_before_send` callback.
  """
  @impl true
  def call(conn, _opts) do
    attributes = %{
      "http.request.method" => conn.method,
      "url.path" => conn.request_path
    }

    span_ctx =
      :otel_tracer.start_span(:opentelemetry.get_tracer(), "frontend.request", %{
        attributes: attributes
      })

    # `attach/1` expects a context map, not a span context: put the span into
    # the current context first, then attach it. `attach/1` returns the
    # previous context, which `register_before_send` restores.
    context = :otel_tracer.set_current_span(:otel_ctx.get_current(), span_ctx)
    previous_context = :otel_ctx.attach(context)

    conn
    |> Plug.Conn.assign(:trace_id, Frontend.Trace.current_trace_id())
    |> Plug.Conn.register_before_send(fn conn ->
      :otel_ctx.detach(previous_context)
      :otel_span.end_span(span_ctx)
      conn
    end)
  end
end
