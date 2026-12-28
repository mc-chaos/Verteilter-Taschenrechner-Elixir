Code.require_file("support/auth_helper.exs", __DIR__)
Code.require_file("support/backend_helper.exs", __DIR__)
Code.require_file("support/stub_backend.exs", __DIR__)
Code.require_file("support/oidc_mock_provider.exs", __DIR__)
Code.require_file("support/oidc_helper.exs", __DIR__)

ExUnit.start()

# Backend.Application skips Repo and RedisConnection in the test environment,
# so the frontend integration tests start them explicitly. The umbrella test
# run shares one node; skip modules another test helper already started.
for {module, fun} <- [{Backend.Repo, :start_link}, {Backend.RedisConnection, :start_link}] do
  unless Process.whereis(module) do
    case apply(module, fun, []) do
      {:ok, _pid} ->
        :ok

      {:error, {:already_started, _pid}} ->
        :ok

      other ->
        raise "could not start #{inspect(module)}: #{inspect(other)}"
    end
  end
end

Ecto.Adapters.SQL.Sandbox.mode(Backend.Repo, :auto)

case Backend.Repo.query("SELECT to_regclass('public.calculations')") do
  {:ok, %{rows: [[nil]]}} ->
    raise "calculations table is missing; run mix ecto.create -r Backend.Repo and " <>
            "mix ecto.migrate -r Backend.Repo with MIX_ENV=test"

  {:ok, _result} ->
    :ok

  {:error, reason} ->
    raise "could not check the test database schema: #{inspect(reason)}"
end
