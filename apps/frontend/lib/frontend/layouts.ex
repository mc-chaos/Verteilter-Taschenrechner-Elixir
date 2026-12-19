defmodule Frontend.Layouts do
  @moduledoc """
  Root layout of the web UI.
  """
  use Phoenix.Component

  def root(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <meta name="csrf-token" content={Plug.CSRFProtection.get_csrf_token()} />
        <title>Distributed Calculator</title>
        <script defer src="/assets/vendor/phoenix.js"></script>
        <script defer src="/assets/vendor/phoenix_live_view.js"></script>
      </head>
      <body>
        {@inner_content}
        <script>
          // No node pipeline: the two dependency browser builds above expose
          // the Phoenix.Socket and LiveView.LiveSocket globals.
          window.addEventListener("DOMContentLoaded", function () {
            var csrf = document
              .querySelector("meta[name='csrf-token']")
              .getAttribute("content")
            var liveSocket = new LiveView.LiveSocket("/live", Phoenix.Socket, {
              params: {_csrf_token: csrf}
            })
            liveSocket.connect()
          })
        </script>
      </body>
    </html>
    """
  end
end
