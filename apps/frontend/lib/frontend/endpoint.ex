defmodule Frontend.Endpoint do
  @moduledoc """
  Phoenix endpoint of the web UI.

  `secret_key_base`, `pubsub_server`, the session `signing_salt` and the
  LiveView `signing_salt` are added at runtime by Frontend.Application unless
  the environment provides them; the port and host come from
  `config/runtime.exs`.
  """
  use Phoenix.Endpoint, otp_app: :frontend

  @doc """
  Session cookie options, resolved at request time.

  The signing salt is runtime configuration (see Frontend.Application), not a
  compile-time literal. The cookie is HttpOnly and SameSite=Lax for the
  session-cookie authentication of `/api/*` (E6); it is marked Secure when the
  configured public URL uses HTTPS, so plain-HTTP loopback development keeps
  working.
  """
  def session_options do
    [
      store: :cookie,
      key: "_frontend_key",
      signing_salt: session_signing_salt(),
      same_site: "Lax",
      http_only: true,
      secure: secure_cookie?()
    ]
  end

  # E6: Secure outside plain-HTTP development. The deployment sets the scheme
  # of the public URL; the loopback default is HTTP.
  defp secure_cookie?, do: Keyword.get(config(:url), :scheme) == "https"

  # The UI is loopback-only. The LiveView socket therefore accepts the
  # configured public host (PHX_HOST, see config/runtime.exs) and both
  # loopback names on the UI port: localhost and the numeric loopback address
  # 127.0.0.1. The port is the URL port the browser uses (8120 by default),
  # not the internal HTTP port. This is an explicit list, not a wildcard.
  @loopback_hosts ["localhost", "127.0.0.1"]

  socket "/live", Phoenix.LiveView.Socket,
    websocket: [
      connect_info: [session: {__MODULE__, :session_options, []}],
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

  # Before the parsers: the Rauthy proxy forwards the request body unchanged.
  plug Frontend.AuthProxy

  plug Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Jason

  plug Plug.MethodOverride
  plug Plug.Head

  # TLS terminates in the nginx sidecar, which forwards plain HTTP with
  # X-Forwarded-Proto/Host/Port. Rewrite the connection from those headers
  # before the session and the router see it, so redirects and Secure
  # cookies follow the browser's https origin. The sidecar must strip
  # client-supplied X-Forwarded-* headers.
  plug Plug.RewriteOn, [:x_forwarded_proto, :x_forwarded_host, :x_forwarded_port]

  plug :load_session
  plug Frontend.Router

  @doc false
  # Loads the session with options resolved at request time, so the signing
  # salt is the runtime value and not a compile-time literal.
  def load_session(conn, _opts) do
    Plug.Session.call(conn, Plug.Session.init(session_options()))
  end

  defp session_signing_salt do
    Application.get_env(:frontend, __MODULE__, [])[:session_signing_salt] ||
      raise "session signing salt is not configured"
  end
end
