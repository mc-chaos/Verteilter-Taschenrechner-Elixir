defmodule Frontend.Layouts do
  @moduledoc """
  Root layout of the web UI.
  """
  use Phoenix.Component
  use Gettext, backend: Frontend.Gettext

  @doc """
  Renders the root layout with the locale switch and the shared browser setup.

  `:inner_content` carries the page body. `:trace_id` and `:locale` fall back
  to the current trace and the default locale when they are not assigned.
  """
  def root(assigns) do
    assigns = assign_new(assigns, :trace_id, fn -> Frontend.Trace.current_trace_id() end)
    assigns = assign_new(assigns, :locale, fn -> Frontend.Locale.default_locale() end)

    ~H"""
    <!DOCTYPE html>
    <html lang={@locale}>
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <meta name="csrf-token" content={Plug.CSRFProtection.get_csrf_token()} />
        <meta name="trace-id" content={@trace_id} />
        <title>Verteilter Taschenrechner · Elixir</title>
        <script defer src="/assets/vendor/phoenix.js"></script>
        <script defer src="/assets/vendor/phoenix_live_view.js"></script>
      </head>
      <body>
        <header class="project-header">
          <p class="project-name">
            <span class="project-label">{gettext("Project")}</span>
            Verteilter Taschenrechner
          </p>
          <p class="project-stack">
            <span class="project-label">{gettext("Stack")}</span>
            Elixir
          </p>
          <nav class="locale-switch" aria-label="Language">
            <a href="?lang=en" lang="en" aria-current={@locale == "en" && "true"}>English</a>
            <a href="?lang=de" lang="de" aria-current={@locale == "de" && "true"}>Deutsch</a>
          </nav>
        </header>
        {@inner_content}
        <script>
          // No node pipeline: the two dependency browser builds above expose
          // the Phoenix.Socket and LiveView.LiveSocket globals.
          window.addEventListener("DOMContentLoaded", function () {
            var csrf = document
              .querySelector("meta[name='csrf-token']")
              .getAttribute("content")
            // Forward the trace ID of the page to later requests: as the
            // x-trace-id header on fetch and as a LiveView connect parameter.
            var traceId = document
              .querySelector("meta[name='trace-id']")
              .getAttribute("content")
            if (traceId && window.fetch) {
              var originalFetch = window.fetch
              window.fetch = function (input, init) {
                init = init || {}
                var headers = new Headers(init.headers || {})
                headers.set("x-trace-id", traceId)
                init.headers = headers
                return originalFetch(input, init)
              }
            }
            var liveSocket = new LiveView.LiveSocket("/live", Phoenix.Socket, {
              params: {_csrf_token: csrf, trace_id: traceId}
            })
            liveSocket.connect()
          })
        </script>
      </body>
    </html>
    """
  end
end
