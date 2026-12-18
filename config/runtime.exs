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

# PHX_HOST is the public host name, PORT the HTTP port of the web UI
# (the only host-published port of the stack).
config :frontend, Frontend.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "8090"))],
  url: [host: System.get_env("PHX_HOST", "localhost"), port: 8090],
  server: true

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
