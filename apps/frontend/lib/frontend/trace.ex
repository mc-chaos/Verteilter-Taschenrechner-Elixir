defmodule Frontend.Trace do
  @moduledoc """
  Per-request trace ID for the web UI.

  The browser pipeline starts a `frontend.request` span, stores its trace ID
  in the session and assigns it to the connection. The layout exposes it as
  `<meta name="trace-id">`; the LiveView connect params carry it forward.
  """

  @behaviour Plug

  import Plug.Conn
  require OpenTelemetry.Tracer, as: Tracer

  alias OpenTelemetry.Span

  @doc "Generates a random 32-character lowercase hex trace ID."
  @spec new_trace_id() :: String.t()
  def new_trace_id do
    16
    |> :crypto.strong_rand_bytes()
    |> Base.encode16(case: :lower)
  end

  @doc """
  Returns the trace ID of the current span when one exists, otherwise the
  trace ID from Logger metadata.
  """
  @spec current_trace_id() :: String.t() | nil
  def current_trace_id do
    case Tracer.current_span_ctx() do
      nil ->
        Logger.metadata()[:trace_id]

      ctx ->
        if valid_span?(ctx) do
          Span.hex_trace_id(ctx)
        else
          Logger.metadata()[:trace_id]
        end
    end
  rescue
    _ -> Logger.metadata()[:trace_id]
  catch
    _, _ -> Logger.metadata()[:trace_id]
  end

  @doc """
  Returns a W3C `traceparent` header value for the current span, or `nil`
  when there is no valid span.
  """
  @spec current_traceparent() :: String.t() | nil
  def current_traceparent do
    ctx = Tracer.current_span_ctx()

    if valid_span?(ctx) do
      case Span.hex_span_ctx(ctx) do
        %{otel_trace_id: trace_id, otel_span_id: span_id, otel_trace_flags: flags}
        when is_binary(trace_id) and is_binary(span_id) ->
          "00-#{trace_id}-#{span_id}-#{flags || "01"}"

        _ ->
          nil
      end
    end
  rescue
    _ -> nil
  catch
    _, _ -> nil
  end

  @impl Plug
  def init(opts), do: opts

  @impl Plug
  def call(conn, _opts) do
    previous = Tracer.current_span_ctx()
    span_ctx = Tracer.start_span("frontend.request", %{attributes: %{}})
    Tracer.set_current_span(span_ctx)
    trace_id = resolve_trace_id(span_ctx)

    conn
    |> put_session("trace_id", trace_id)
    |> assign(:trace_id, trace_id)
    |> put_private(:frontend_trace_span, span_ctx)
    |> put_private(:frontend_trace_previous, previous)
    |> register_before_send(fn conn ->
      finish_span(conn)
      conn
    end)
  end

  defp resolve_trace_id(span_ctx) do
    if valid_span?(span_ctx) do
      Span.hex_trace_id(span_ctx)
    else
      new_trace_id()
    end
  end

  defp finish_span(conn) do
    case conn.private[:frontend_trace_span] do
      nil ->
        :ok

      span_ctx ->
        Span.end_span(span_ctx)

        case conn.private[:frontend_trace_previous] do
          nil -> Tracer.set_current_span(:undefined)
          previous -> Tracer.set_current_span(previous)
        end
    end
  rescue
    _ -> :ok
  catch
    _, _ -> :ok
  end

  defp valid_span?(ctx) do
    ctx not in [nil, :undefined] and Span.is_valid(ctx)
  rescue
    _ -> false
  catch
    _, _ -> false
  end
end
