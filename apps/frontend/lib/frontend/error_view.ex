defmodule Frontend.ErrorView do
  @moduledoc "Minimal HTML error renderer for Phoenix endpoint errors."

  use Phoenix.Component

  def render(_template, assigns) do
    reason =
      case assigns[:reason] do
        %{__exception__: true} = error -> Exception.message(error)
        nil -> "request failed"
        value when is_binary(value) -> value
        value -> inspect(value)
      end

    assigns =
      assigns
      |> Map.put(:status_code, Map.get(assigns, :status) || 500)
      |> Map.put(:reason_text, reason)

    ~H"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8" />
        <title>{@status_code}</title>
      </head>
      <body>
        <h1>{@status_code}</h1>
        <p>{@reason_text}</p>
      </body>
    </html>
    """
  end
end
