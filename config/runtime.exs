import Config

# Runtime configuration from environment variables.
#
# This file is evaluated when the release (or `mix run`) starts, so the
# values below never end up in a build artifact. Every variable has a
# localhost default so `mix compile` and local development work without an
# environment file. The variable names and neutral placeholders are
# documented in config/env-template; real values live in the environment
# (podman-compose reads `.env`) or in an untracked local file. Never commit
# secrets.

# --- Database (PostgreSQL) -------------------------------------------------

database_host = System.get_env("DATABASE_HOST", "localhost")
database_port = String.to_integer(System.get_env("DATABASE_PORT", "5432"))
database_user = System.get_env("DATABASE_USER", "calculator")
pw = System.get_env("DATABASE_PASSWORD", "replace-me")
database_name = System.get_env("DATABASE_NAME", "calculator_dev")

config :backend, Backend.Repo,
  hostname: database_host,
  port: database_port,
  username: database_user,
  password: pw,
  database: database_name,
  pool_size: String.to_integer(System.get_env("DATABASE_POOL_SIZE", "10"))

# --- Message queue (Redis) -------------------------------------------------

config :backend, :redis,
  host: System.get_env("REDIS_HOST", "localhost"),
  port: String.to_integer(System.get_env("REDIS_PORT", "6379"))

# --- Web UI ----------------------------------------------------------------

# PHX_HOST is the public host name, PORT the HTTP port the frontend listens
# on inside its container and WEBUI_PORT the published loopback port (the only
# host-published port of the stack). The endpoint URL uses WEBUI_PORT so the
# public URL and every derived redirect follow one variable.
phx_host = System.get_env("PHX_HOST", "localhost")
webui_port = String.to_integer(System.get_env("WEBUI_PORT", "8120"))

config :frontend, Frontend.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "8120"))],
  url: [host: phx_host, port: webui_port],
  server: true

# --- Authentication (Rauthy OIDC) ------------------------------------------

# Rauthy is internal-only. The browser reaches it through the frontend proxy
# on the public origin, so the issuer and the exact loopback redirect URI are
# derived from WEBUI_SCHEME and WEBUI_PORT, never from literals. WEBUI_SCHEME
# is https when the TLS sidecar serves the web UI and http for the plain
# stack; RAUTHY_REDIRECT_URI still overrides the derived redirect URI.
webui_scheme = System.get_env("WEBUI_SCHEME", "http")
rauthy_origin = "#{webui_scheme}://localhost:#{webui_port}"

rauthy_config =
  [
    issuer_url:
      System.get_env("RAUTHY_ISSUER_URL", "#{webui_scheme}://#{phx_host}:#{webui_port}/auth/v1"),
    internal_url: System.get_env("RAUTHY_INTERNAL_URL", "http://rauthy:8080"),
    client_id: System.get_env("RAUTHY_CLIENT_ID", "vt-frontend"),
    redirect_uri: System.get_env("RAUTHY_REDIRECT_URI", "#{rauthy_origin}/auth/callback")
  ]
  |> Keyword.put(:client_secret, System.get_env("RAUTHY_CLIENT_SECRET"))

config :frontend, :rauthy, rauthy_config
config :backend, :rauthy, Keyword.take(rauthy_config, [:issuer_url, :internal_url])

# --- Distributed Erlang ----------------------------------------------------

# RELEASE_NODE (name@host) and RELEASE_COOKIE are also read directly by the
# release launcher. Mirror them into the application config so a plain
# `mix run` sees the same identity.
if release_node = System.get_env("RELEASE_NODE") do
  config :backend, :release_node, release_node
end

if release_cookie = System.get_env("RELEASE_COOKIE") do
  config :backend, :release_cookie, release_cookie
end

# --- OpenTelemetry ---------------------------------------------------------

# OTLP endpoint of the collector. The exporter uses gRPC, so the port is the
# collector's gRPC receiver (4317). podman-compose points this at the
# collector service; localhost is the local default.
otlp_endpoint = System.get_env("OTEL_EXPORTER_OTLP_ENDPOINT", "http://localhost:4317")

# Service name of this app in the collector. A release sets RELEASE_NAME
# (frontend, backend, calc_add); OTEL_SERVICE_NAME overrides it.
service_name =
  System.get_env("OTEL_SERVICE_NAME") ||
    System.get_env("RELEASE_NAME") ||
    "verteilter-taschenrechner"

config :opentelemetry,
  # Batch processing keeps export off the request path: an unreachable
  # collector never blocks a calculation.
  span_processor: :batch,
  traces_exporter: :otlp,
  resource: [service: [name: service_name]]

config :opentelemetry_exporter,
  otlp_protocol: :grpc,
  otlp_endpoint: otlp_endpoint
