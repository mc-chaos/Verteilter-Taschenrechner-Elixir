defmodule Frontend.Oidc do
  @moduledoc """
  OpenID Connect client configuration for the Rauthy identity provider.

  Everything comes from the runtime environment: the issuer (or an explicit
  discovery URI), the client id and the client secret. No secret has a
  default; without one the callback refuses to exchange a code.

  The redirect URI is derived from the configured public endpoint URL
  (`PHX_HOST` and `WEBUI_PORT`, see `config/runtime.exs`), never from a
  literal port, because Rauthy matches redirect URIs exactly.
  """

  @scope "openid profile email"

  @doc """
  Returns the configuration map expected by `OpenIDConnect`.
  """
  def config do
    %{
      discovery_document_uri: discovery_document_uri(),
      client_id: client_id(),
      response_type: "code",
      scope: @scope
    }
    |> Map.put(:client_secret, client_secret())
  end

  @doc """
  Returns true when a client id and a client secret are configured.

  The authorization redirect only needs the client id, but a login is not
  useful without the secret, so the callback checks both.
  """
  def configured? do
    is_binary(client_id()) and is_binary(client_secret())
  end

  @doc """
  Returns the exact redirect URI registered with Rauthy.

  It follows the configured public endpoint URL; the port is the UI port
  variable, not a literal.
  """
  def redirect_uri do
    rauthy()[:redirect_uri] || env("RAUTHY_REDIRECT_URI") || public_origin() <> "/auth/callback"
  end

  @doc """
  Builds the authorization redirect URI with state and a PKCE challenge.
  """
  def authorization_uri(state, code_challenge) do
    OpenIDConnect.authorization_uri(config(), redirect_uri(), %{
      state: state,
      code_challenge: code_challenge,
      code_challenge_method: "S256"
    })
  end

  @doc """
  Exchanges an authorization code for tokens, proving the PKCE verifier.
  """
  def fetch_tokens(code, code_verifier) do
    OpenIDConnect.fetch_tokens(config(), %{
      code: code,
      redirect_uri: redirect_uri(),
      code_verifier: code_verifier
    })
  end

  @doc """
  Verifies an ID token signature, audience and expiry and returns its claims.
  """
  def verify(id_token), do: OpenIDConnect.verify(config(), id_token)

  @doc """
  Builds the Rauthy end-session URI for the given ID token, if the provider
  publishes an end-session endpoint.
  """
  def end_session_uri(id_token) do
    params =
      if is_binary(id_token) do
        %{id_token_hint: id_token, post_logout_redirect_uri: public_origin() <> "/"}
      else
        %{}
      end

    OpenIDConnect.end_session_uri(config(), params)
  end

  defp discovery_document_uri do
    env("RAUTHY_DISCOVERY_URI") || issuer() <> "/.well-known/openid-configuration"
  end

  defp issuer do
    env("RAUTHY_ISSUER_URL") || rauthy()[:issuer_url] ||
      raise "RAUTHY_ISSUER_URL is not configured"
  end

  defp client_id, do: env("RAUTHY_CLIENT_ID") || rauthy()[:client_id]

  defp client_secret, do: env("RAUTHY_CLIENT_SECRET") || rauthy()[:client_secret]

  defp public_origin do
    url = Application.get_env(:frontend, Frontend.Endpoint, [])[:url] || []
    host = Keyword.get(url, :host, "localhost")
    port = Keyword.fetch!(url, :port)
    "http://#{host}:#{port}"
  end

  defp rauthy, do: Application.get_env(:frontend, :rauthy, [])

  defp env(name), do: System.get_env(name)
end
