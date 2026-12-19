defmodule Frontend.ErrorView do
  @moduledoc """
  Error pages of the web UI.

  Phoenix renders these when a request raises (`500`) or hits no route
  (`404`). The pages are plain HTML without external assets, so they render
  even when the application itself is in trouble. The original exception is
  not swallowed: Phoenix logs it and re-raises it after the page is sent.
  """
  use Phoenix.Component

  embed_templates("templates/error/*")

  @doc """
  Fallback for status codes without a dedicated template.

  Keeps the error page itself from raising, which would mask the original
  error.
  """
  def render(_template, assigns) do
    assigns = Map.put_new(assigns, :status, 500)

    ~H"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8" />
        <title>Error {@status}</title>
      </head>
      <body>
        <h1>Error {@status}</h1>
        <p>The request could not be completed.</p>
      </body>
    </html>
    """
  end
end
