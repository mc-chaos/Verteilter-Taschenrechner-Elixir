import Config

# Compile-time configuration shared by the umbrella apps. Runtime values
# (database, Redis, gRPC targets, OIDC, OTLP) live in config/runtime.exs.

config :logger, level: :info

config :logger, :console,
  format: "$time [$level] $metadata$message\n",
  metadata: [:component, :correlation_id, :trace_id, :request_id]

# Ecto repositories that `mix ecto.*` should know about.
config :backend, ecto_repos: [Backend.Repo]

if config_env() == :test do
  import_config "test.exs"
end
