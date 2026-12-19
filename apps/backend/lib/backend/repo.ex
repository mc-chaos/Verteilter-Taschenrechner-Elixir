defmodule Backend.Repo do
  @moduledoc false
  use Ecto.Repo,
    otp_app: :backend,
    adapter: Ecto.Adapters.Postgres

  @doc false
  @impl true
  def init(_type, config) do
    {:ok, Keyword.merge(config, pool_options())}
  end

  # The integration tests start and restart the pool themselves and query it
  # right away (migrations in setup, the recovery request after an outage).
  # The default pool drops such a request after roughly 50 ms while the first
  # connection is still being established. In the test environment the queue
  # is therefore patient and the checkout bounded; every other environment
  # keeps the DBConnection defaults.
  defp pool_options do
    if Code.ensure_loaded?(Mix) and Mix.env() == :test do
      [checkout_timeout: 4_000, queue_target: 10_000, queue_interval: 10_000]
    else
      []
    end
  end
end
