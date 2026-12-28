import Config

# Runtime configuration for the umbrella apps. Everything here comes from the
# environment (podman-compose reads `.env`; see config/env-template for the
# placeholders). No real secret is kept in this repository.

get_env = fn name, default ->
  case System.get_env(name) do
    nil -> default
    "" -> default
    value -> value
  end
end

# Reject the repository placeholder and values that are too short for their
# purpose instead of silently signing with a repo-known value.
validate_secret = fn name, value, min_bytes ->
  if is_binary(value) do
    if value == "replace-me" do
      raise "environment variable #{name} still holds the placeholder from " <>
              "config/env-template; set a real random value"
    end

    if byte_size(value) < min_bytes do
      raise "environment variable #{name} must be at least #{min_bytes} bytes, " <>
              "got #{byte_size(value)}"
    end
  end

  value
end

parse_int = fn name, default ->
  case System.get_env(name) do
    nil ->
      default

    "" ->
      default

    value ->
      case Integer.parse(value) do
        {int, ""} when int > 0 ->
          int

        _ ->
          raise "environment variable #{name} must be a positive integer, got: #{inspect(value)}"
      end
  end
end

webui_scheme = get_env.("WEBUI_SCHEME", "http")
phx_host = get_env.("PHX_HOST", "localhost")
webui_port = parse_int.("WEBUI_PORT", 8120)
public_origin = "#{webui_scheme}://#{phx_host}:#{webui_port}"

# --- Database (PostgreSQL) -------------------------------------------------

config :backend, Backend.Repo,
  hostname: get_env.("DATABASE_HOST", "localhost"),
  port: parse_int.("DATABASE_PORT", 5432),
  username: get_env.("DATABASE_USER", "calculator"),
  password: get_env.("DATABASE_PASSWORD", "replace-me"),
  database: get_env.("DATABASE_NAME", "calculator_dev"),
  pool_size: parse_int.("DATABASE_POOL_SIZE", 10),
  show_sensitive_data_on_connection_error: false

# --- Redis (result stream, no persistence, no authentication) --------------

config :backend, :redis,
  host: get_env.("REDIS_HOST", "localhost"),
  port: parse_int.("REDIS_PORT", 6379)

# --- gRPC service targets --------------------------------------------------

backend_grpc_port = parse_int.("BACKEND_GRPC_PORT", 50051)

config :backend, :grpc,
  bind: get_env.("BACKEND_GRPC_BIND_HOST", "0.0.0.0"),
  port: backend_grpc_port

config :frontend, :backend_client,
  host: get_env.("BACKEND_GRPC_HOST", "localhost"),
  port: backend_grpc_port,
  timeout: parse_int.("BACKEND_GRPC_TIMEOUT_MS", 4500)

calc_add_port = parse_int.("CALC_ADD_GRPC_PORT", 50052)
calc_sub_port = parse_int.("CALC_SUB_GRPC_PORT", 50053)
calc_mul_port = parse_int.("CALC_MUL_GRPC_PORT", 50054)
calc_div_port = parse_int.("CALC_DIV_GRPC_PORT", 50055)

config :backend, Backend.Calculator,
  add: [host: get_env.("CALC_ADD_HOST", "localhost"), port: calc_add_port],
  sub: [host: get_env.("CALC_SUB_HOST", "localhost"), port: calc_sub_port],
  mul: [host: get_env.("CALC_MUL_HOST", "localhost"), port: calc_mul_port],
  div: [host: get_env.("CALC_DIV_HOST", "localhost"), port: calc_div_port]

config :calc_add, :grpc, bind: "0.0.0.0", port: calc_add_port
config :calc_sub, :grpc, bind: "0.0.0.0", port: calc_sub_port
config :calc_mul, :grpc, bind: "0.0.0.0", port: calc_mul_port
config :calc_div, :grpc, bind: "0.0.0.0", port: calc_div_port

# --- Frontend (Phoenix endpoint, OIDC) -------------------------------------

# No placeholder fallback: podman-compose requires both values, and a direct
# Mix/release start without them leaves them absent so the endpoint fails
# closed. In test env only, deterministic non-placeholder fixtures keep
# `mix test` self-contained without weakening prod/dev validation.
test_secret_key_base =
  "test-only-fixed-secret-key-base-not-for-production-use-0123456789abcdef"

test_signing_salt = "test-only-signing-salt"

secret_key_base =
  if config_env() == :test and get_env.("SECRET_KEY_BASE", nil) == nil do
    validate_secret.("SECRET_KEY_BASE", test_secret_key_base, 64)
  else
    validate_secret.("SECRET_KEY_BASE", get_env.("SECRET_KEY_BASE", nil), 64)
  end

signing_salt =
  if config_env() == :test and get_env.("LIVE_VIEW_SIGNING_SALT", nil) == nil do
    validate_secret.("LIVE_VIEW_SIGNING_SALT", test_signing_salt, 8)
  else
    validate_secret.("LIVE_VIEW_SIGNING_SALT", get_env.("LIVE_VIEW_SIGNING_SALT", nil), 8)
  end

config :frontend, Frontend.Endpoint,
  server: config_env() != :test,
  http: [ip: {0, 0, 0, 0}, port: parse_int.("PORT", 4000)],
  url: [host: phx_host, port: webui_port, scheme: webui_scheme],
  secret_key_base: secret_key_base,
  live_view: [signing_salt: signing_salt]

# The issuer, client and redirect URI follow WEBUI_SCHEME, PHX_HOST and
# WEBUI_PORT by default; the redirect URI is exact and includes the port.
issuer = get_env.("OIDC_ISSUER", "#{public_origin}/auth/v1")
client_id = get_env.("OIDC_CLIENT_ID", get_env.("RAUTHY_CLIENT_ID", "verteilter-taschenrechner"))
client_secret_value = get_env.("OIDC_CLIENT_SECRET", get_env.("RAUTHY_CLIENT_SECRET", nil))

redirect_uri =
  get_env.(
    "OIDC_REDIRECT_URI",
    get_env.("RAUTHY_REDIRECT_URI", "#{public_origin}/auth/callback")
  )

# The public issuer is used for browser-facing authorization/logout and token
# validation; token exchange and JWKS are fetched over the internal compose
# network from Rauthy directly (no discovery fallback needed).
issuer_base = String.trim_trailing(issuer, "/")
internal_issuer =
  String.trim_trailing(get_env.("OIDC_INTERNAL_ISSUER", "http://rauthy:8080/auth/v1"), "/")

config :frontend, Frontend.Oidc,
  issuer: issuer,
  client_id: client_id,
  client_secret: client_secret_value, # placeholder / environment value
  redirect_uri: redirect_uri,
  authorization_endpoint: "#{issuer_base}/oidc/authorize",
  token_endpoint: "#{internal_issuer}/oidc/token",
  jwks_uri: "#{internal_issuer}/oidc/certs",
  end_session_endpoint: "#{issuer_base}/oidc/logout"

# --- OpenTelemetry (OTLP/gRPC, batch) --------------------------------------

otel_endpoint = get_env.("OTEL_EXPORTER_OTLP_ENDPOINT", "http://localhost:4317")

config :opentelemetry,
  traces_exporter: :otlp,
  metrics_exporter: :otlp,
  logs_exporter: :otlp,
  otlp_protocol: :grpc,
  otlp_endpoint: otel_endpoint,
  span_processor: :batch

config :opentelemetry_exporter,
  otlp_protocol: :grpc,
  otlp_endpoint: otel_endpoint

config :backend, :otel, service_name: get_env.("OTEL_SERVICE_NAME", "backend")
config :frontend, :otel, service_name: get_env.("OTEL_SERVICE_NAME", "frontend")
config :calc_add, :otel, service_name: get_env.("OTEL_SERVICE_NAME", "calc_add")
config :calc_sub, :otel, service_name: get_env.("OTEL_SERVICE_NAME", "calc_sub")
config :calc_mul, :otel, service_name: get_env.("OTEL_SERVICE_NAME", "calc_mul")
config :calc_div, :otel, service_name: get_env.("OTEL_SERVICE_NAME", "calc_div")
