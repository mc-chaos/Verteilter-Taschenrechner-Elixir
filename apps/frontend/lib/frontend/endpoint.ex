defmodule Frontend.Endpoint do
  @moduledoc """
  Phoenix endpoint of the web UI.

  `secret_key_base`, `pubsub_server` and the LiveView `signing_salt` are added
  at runtime by Frontend.Application unless the environment provides them;
  the port and host come from `config/runtime.exs`.
  """
  use Phoenix.Endpoint, otp_app: :frontend

  @session_options [
    store: :cookie,
    key: "_frontend_key",
    signing_salt: "m1-frontend-session",
    same_site: "Lax"
  ]

  # The UI is loopback-only. The LiveView socket therefore accepts the
  # configured public host (PHX_HOST, see config/runtime.exs) and both
  # loopback names on the UI port: localhost and the numeric loopback address
  # 127.0.0.1. The port is the URL port the browser uses (8090 by default),
  # not the internal HTTP port. This is an explicit list, not a wildcard.
  @loopback_hosts ["localhost", "127.0.0.1"]

  socket "/live", Phoenix.LiveView.Socket,
    websocket: [
      connect_info: [session: @session_options],
      check_origin: {__MODULE__, :origin_allowed?, []}
    ]

  @doc """
  Returns true for websocket origins on the UI port whose host is the
  configured public host or one of the loopback names.

  Used as the `check_origin` MFA of the LiveView socket. It reads the URL
  config at request time, so `PHX_HOST` and the UI port stay authoritative.
  """
  def origin_allowed?(%URI{host: host, port: port, scheme: scheme})
      when scheme in ["http", "https"] do
    url = config(:url)
    allowed_hosts = [url[:host] |> to_string() | @loopback_hosts]

    host in allowed_hosts and port == url[:port]
  end

  def origin_allowed?(_origin), do: false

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
