defmodule Frontend.Endpoint do
  @moduledoc """
  Phoenix endpoint of the web UI.

  `secret_key_base`, `pubsub_server` and the LiveView `signing_salt` are added
  at runtime by `Frontend.Application` unless the environment provides them;
  the port and host come from `config/runtime.exs`.
  """
  use Phoenix.Endpoint, otp_app: :frontend

  @session_options [
    store: :cookie,
    key: "_frontend_key",
    signing_salt: "m1-frontend-session",
    same_site: "Lax"
  ]

  socket "/live", Phoenix.LiveView.Socket, websocket: [connect_info: [session: @session_options]]

  plug Plug.RequestId
  plug Frontend.TracePlug
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  # LiveView client assets. The project deliberately has no node/esbuild
  # pipeline, so the browser builds shipped inside the dependencies are
  # served directly from their priv/static. `from: {app, path}` resolves the
  # app's priv directory, which also works from a release.
  plug Plug.Static,
    at: "/assets/vendor",
    from: {:phoenix, "priv/static"},
    only: ["phoenix.js"]

  plug Plug.Static,
    at: "/assets/vendor",
    from: {:phoenix_live_view, "priv/static"},
    only: ["phoenix_live_view.js"]

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Jason

  plug Plug.MethodOverride
  plug Plug.Head
  plug Plug.Session, @session_options
  plug Frontend.Router
end
