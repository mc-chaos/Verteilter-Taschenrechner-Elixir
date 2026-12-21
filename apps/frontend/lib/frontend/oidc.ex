defmodule Frontend.Oidc do
  @moduledoc """
  OpenID Connect client configuration for the Rauthy identity provider.

  Everything comes from the runtime environment: the public issuer, the
  internal Rauthy URL, the client id and the client secret. No secret has a
  default; without one the callback refuses to exchange a code.

  The two Rauthy URLs serve different sides of the flow:

    * server-side calls (discovery, token exchange, JWKS, userinfo,
      revocation) use `RAUTHY_INTERNAL_URL`, because the frontend container
      cannot reach the public UI origin;
    * browser-side values (authorization URL, redirect URI, end-session
      redirect) use the public issuer, because they are followed by the
      browser, not by the container.

  Rauthy publishes its endpoints under the public issuer even when the
  discovery document is fetched from the internal URL. The discovery endpoint
  therefore fetches the document internally and rewrites the endpoint URLs for
  the side that calls them.
  """

  require Logger

  @scope "openid profile email"

  # Endpoints the browser follows. They stay on the public issuer.
  @browser_urls ~w(authorization_endpoint end_session_endpoint check_session_iframe
                   frontchannel_logout_uri)

  # Endpoints only the frontend server calls. They move to the internal URL.
  @server_urls ~w(jwks_uri token_endpoint userinfo_endpoint registration_endpoint
                  introspection_endpoint revocation_endpoint device_authorization_endpoint
                  pushed_authorization_request_endpoint)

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

  The library takes the authorization endpoint from the discovery document;
  the discovery endpoint keeps that endpoint on the public issuer, so the
  browser is redirected to a URL it can reach.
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

  The end-session endpoint stays on the public issuer (the browser follows the
  redirect); the post-logout target is the public UI origin.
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

  @doc """
  Fetches Rauthy's discovery document internally and rewrites its endpoints.

  Server-only endpoints point at the internal URL, browser endpoints at the
  public issuer. Returns `{:ok, document}` or `{:error, reason}` with a logged
  reason, so a misconfiguration is visible instead of surfacing as a 503.
  """
  def discovery_document do
    with {:ok, internal} <- internal_origin(),
         {:ok, public} <- public_issuer(),
         {:ok, uri} <- internal_discovery_uri(internal, public),
         {:ok, body} <- http_get(uri),
         {:ok, document} when is_map(document) <- Jason.decode(body) do
      {:ok, rewrite(document, internal, public)}
    else
      {:error, reason} ->
        Logger.error("OIDC discovery document is unavailable: #{inspect(reason)}")
        {:error, reason}

      other ->
        Logger.error("OIDC discovery document is invalid: #{inspect(other)}")
        {:error, :invalid_document}
    end
  end

  @doc """
  Rewrites a discovery document for the two sides of the flow.

  Exposed for the discovery endpoint; `discovery_document/0` is the normal
  entry point.
  """
  def rewrite(document, internal, public) do
    Enum.into(document, %{}, fn {key, value} ->
      cond do
        key in @browser_urls and is_binary(value) -> {key, rebase(value, public)}
        key in @server_urls and is_binary(value) -> {key, rebase(value, internal)}
        true -> {key, value}
      end
    end)
  end

  # Replaces scheme, host and port of a URL, keeping its path and query. The
  # configured bases are origins; a path prefix would belong to the source URL.
  defp rebase(url, base) do
    source = URI.parse(url)
    target = URI.parse(base)
    URI.to_string(%{source | scheme: target.scheme, host: target.host, port: target.port})
  end

  defp internal_discovery_uri(internal, public) do
    uri = rebase(public <> "/.well-known/openid-configuration", internal)
    {:ok, uri}
  end

  # The library fetches this document from the frontend itself, so the URI is
  # reachable from inside the container even when the public origin is not.
  defp discovery_document_uri do
    env("RAUTHY_DISCOVERY_URI") || local_discovery_uri()
  end

  defp local_discovery_uri do
    port =
      Application.get_env(:frontend, Frontend.Endpoint, [])
      |> Keyword.get(:http, [])
      |> Keyword.get(:port, 4000)

    "http://localhost:#{port}/auth/oidc-discovery"
  end

  defp internal_origin do
    case env("RAUTHY_INTERNAL_URL") || rauthy()[:internal_url] do
      url when is_binary(url) and url != "" ->
        {:ok, url}

      _ ->
        {:error, :internal_url_not_configured}
    end
  end

  defp public_issuer do
    case env("RAUTHY_ISSUER_URL") || rauthy()[:issuer_url] do
      url when is_binary(url) and url != "" -> {:ok, url}
      _ -> {:error, :issuer_url_not_configured}
    end
  end

  defp http_get(uri) do
    request = {String.to_charlist(uri), []}

    case :httpc.request(:get, request, [timeout: 10_000, connect_timeout: 3_000],
           body_format: :binary
         ) do
      {:ok, {{_version, status, _reason}, _headers, body}} when status in 200..299 ->
        {:ok, body}

      {:ok, {{_version, status, _reason}, _headers, _body}} ->
        {:error, {:http_status, status}}

      {:error, reason} ->
        {:error, reason}
    end
  rescue
    error -> {:error, Exception.message(error)}
  end

  defp client_id, do: env("RAUTHY_CLIENT_ID") || rauthy()[:client_id]

  defp client_secret, do: env("RAUTHY_CLIENT_SECRET") || rauthy()[:client_secret]

  defp public_origin do
    url = Application.get_env(:frontend, Frontend.Endpoint, [])[:url] || []
    scheme = url |> Keyword.get(:scheme, "http") |> to_string()
    host = Keyword.get(url, :host, "localhost")
    port = Keyword.fetch!(url, :port)
    "#{scheme}://#{host}:#{port}"
  end

  defp rauthy, do: Application.get_env(:frontend, :rauthy, [])

  defp env(name), do: System.get_env(name)
end
