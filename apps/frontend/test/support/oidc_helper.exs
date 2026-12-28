defmodule Frontend.OidcTestHelper do
  @moduledoc """
  Configuration helpers for the OIDC tests: starts the local mock provider
  and points `Frontend.Oidc` at it, restoring the previous configuration on
  exit.
  """

  @client_id "frontend-test-client"
  @example_secret "example-client-secret"
  @code "authorization-code"
  @code_verifier "pkce-verifier"

  def client_id, do: @client_id
  def client_secret, do: @example_secret
  def example_secret, do: @example_secret
  def code, do: @code
  def code_verifier, do: @code_verifier

  @doc "Starts the mock provider with test defaults and the test process notified."
  def start_provider(overrides \\ []) do
    opts =
      Keyword.merge(
        [
          client_id: @client_id,
          client_secret: @example_secret,
          code: @code,
          code_verifier: @code_verifier,
          claims: %{"sub" => "user-1", "roles" => ["admin", "user"]},
          notify: self()
        ],
        overrides
      )

    Frontend.OidcMockProvider.start(opts)
  end

  @doc "Configures `Frontend.Oidc` with explicit endpoints pointing at the provider."
  def configure(provider, overrides \\ []) do
    config =
      Keyword.merge(
        [
          issuer: provider.base,
          client_id: @client_id,
          client_secret: @example_secret,
          redirect_uri: provider.base <> "/auth/callback",
          authorization_endpoint: provider.base <> "/authorize",
          token_endpoint: provider.base <> "/token",
          end_session_endpoint: provider.base <> "/logout",
          post_logout_redirect_uri: provider.base <> "/",
          jwks: provider.jwks
        ],
        overrides
      )

    put_config(config)
  end

  @doc "Puts a config for `Frontend.Oidc` and restores the previous one on exit."
  def put_config(config) do
    previous = Application.get_env(:frontend, Frontend.Oidc)
    Application.put_env(:frontend, Frontend.Oidc, config)
    ExUnit.Callbacks.on_exit(fn -> restore(previous) end)
    config
  end

  defp restore(nil), do: Application.delete_env(:frontend, Frontend.Oidc)
  defp restore(value), do: Application.put_env(:frontend, Frontend.Oidc, value)
end
