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
        <title>Distributed Calculator</title>
      </head>
      <body>
        {@inner_content}
      </body>
    </html>
    """
  end
end
