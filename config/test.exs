import Config

# Test configuration matching .github/workflows/ci.yml: PostgreSQL and Redis on
# localhost with throwaway credentials. No real secrets.

config :logger, level: :warning

config :backend, Backend.Repo,
  hostname: "localhost",
  port: 5432,
  username: "calculator",
  password: "replace-me",
  database: "calculator_dev",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10

config :backend, :redis,
  host: "localhost",
  port: 6379

config :frontend, Frontend.Endpoint, server: false
