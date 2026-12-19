defmodule Backend.Repo do
  @moduledoc false
  use Ecto.Repo,
    otp_app: :backend,
    adapter: Ecto.Adapters.Postgres

  @doc false
  @impl true
  def init(_type, config) do
    # The application config wins: tests tune the pool per case (for example
    # the failure tests bound the queue) and must not be overridden here.
    {:ok, Keyword.merge(pool_options(), config)}
  end

  # The integration tests start and restart the pool themselves and query it
  # right away (migrations in setup, the recovery request after an outage).
  # The default pool drops such a request after roughly 50 ms while the first
  # connection is still being established. In the test environment the queue
  # is therefore patient; every other environment keeps the DBConnection
  # defaults. These are only fallbacks: a test that sets its own pool options
  # in the application config overrides them. The checkout is bounded by
  # `:timeout`, which belongs to the caller (Ecto), not to the pool.
  defp pool_options do
    if Code.ensure_loaded?(Mix) and Mix.env() == :test do
      [queue_target: 10_000, queue_interval: 10_000]
    else
      []
    end
  end
end
