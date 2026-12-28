defmodule Frontend.Layouts do
  @moduledoc """
  HTML layouts for the frontend.

  The root layout exposes `<html lang>`, the locale switch (`?lang=en` /
  `?lang=de`), the CSRF token and the trace ID metadata; the app layout wraps
  LiveView content.
  """

  use Phoenix.Component
  use Gettext, backend: Frontend.Gettext

  embed_templates("layouts/*")
end
