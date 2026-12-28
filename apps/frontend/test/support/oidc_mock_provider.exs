defmodule Frontend.OidcMockProvider do
  @moduledoc false
  # Minimal OpenID Connect provider for the OIDC tests.
  #
  # It serves a discovery document, a JWKS and a token endpoint on an
  # ephemeral port, so the OIDC client is exercised without a running Rauthy.
  # ID tokens are signed with a throwaway Ed25519 key that is published
  # through the static JWKS.

  import Plug.Conn

  @behaviour Plug

  @impl true
  def init(opts), do: Map.new(opts)

  @impl true
  def call(conn, opts) do
    case {conn.method, conn.request_path} do
      {"GET", "/.well-known/openid-configuration"} ->
        json(conn, discovery(conn))

      {"GET", "/jwks"} ->
        json(conn, %{"keys" => opts.jwks})

      {"POST", "/token"} ->
        token(conn, opts)

      {"GET", "/authorize"} ->
        send_resp(conn, 200, "authorize")

      {"GET", "/logout"} ->
        send_resp(conn, 200, "logout")

      _other ->
        send_resp(conn, 404, "not found")
    end
  end

  @doc "Starts the mock provider on an ephemeral port."
  def start(opts \\ []) do
    {public, private} = Keyword.get(opts, :key) || :crypto.generate_key(:eddsa, :ed25519)

    jwk = %{
      "kty" => "OKP",
      "crv" => "Ed25519",
      "kid" => "test-key",
      "alg" => "EdDSA",
      "use" => "sig",
      "x" => base64(public)
    }

    opts =
      opts
      |> Keyword.put_new(:client_id, "frontend-test-client")
      |> Keyword.put_new(:client_secret, "example-client-secret")
      |> Keyword.put_new(:code, "authorization-code")
      |> Keyword.put_new(:code_verifier, "pkce-verifier")
      |> Keyword.put_new(:claims, %{})
      |> Keyword.put_new(:jwks, [jwk])
      |> Keyword.put(:signing_key, private)

    ref = :"oidc_mock_#{System.unique_integer([:positive])}"

    {:ok, _pid} = Plug.Cowboy.http(__MODULE__, opts, port: 0, ref: ref)
    port = :ranch.get_port(ref)
    base = "http://localhost:#{port}"

    ExUnit.Callbacks.on_exit(fn -> Plug.Cowboy.shutdown(ref) end)

    %{base: base, port: port, jwks: %{"keys" => opts[:jwks]}, signing_pair: {public, private}}
  end

  defp discovery(conn) do
    base = base_url(conn)

    %{
      "issuer" => base,
      "authorization_endpoint" => base <> "/authorize",
      "token_endpoint" => base <> "/token",
      "userinfo_endpoint" => base <> "/userinfo",
      "end_session_endpoint" => base <> "/logout",
      "jwks_uri" => base <> "/jwks",
      "response_types_supported" => ["code"],
      "claims_supported" => ["sub", "roles"]
    }
  end

  defp token(conn, opts) do
    {:ok, body, conn} = read_body(conn)
    params = URI.decode_query(body)

    case opts[:notify] do
      nil -> :ok
      pid -> send(pid, {:token_request, params})
    end

    cond do
      opts[:reject_token] ->
        send_resp(conn, 400, "invalid token request")

      params["grant_type"] != "authorization_code" ->
        send_resp(conn, 400, "invalid grant type")

      params["code"] != opts[:code] ->
        send_resp(conn, 400, "invalid code")

      params["code_verifier"] != opts[:code_verifier] ->
        send_resp(conn, 400, "invalid code verifier")

      params["client_id"] != opts[:client_id] ->
        send_resp(conn, 400, "invalid client")

      params["client_secret"] != opts[:client_secret] ->
        send_resp(conn, 400, "invalid client secret")

      true ->
        json(conn, %{
          "access_token" => "access-token",
          "token_type" => "Bearer",
          "id_token" => id_token(conn, opts)
        })
    end
  end

  defp id_token(conn, opts) do
    now = System.system_time(:second)

    claims =
      Map.merge(
        %{
          "iss" => base_url(conn),
          "aud" => opts[:client_id],
          "sub" => "user-1",
          "iat" => now,
          "exp" => now + 300
        },
        opts[:claims] || %{}
      )

    sign(claims, opts[:signing_key])
  end

  @doc "Signs a JWT with the EdDSA key and header used by the mock provider."
  def sign(claims, signing_key, header \\ %{}) do
    header = Map.merge(%{"alg" => "EdDSA", "typ" => "JWT", "kid" => "test-key"}, header)
    signing_input = base64(Jason.encode!(header)) <> "." <> base64(Jason.encode!(claims))
    signature = :crypto.sign(:eddsa, :none, signing_input, [signing_key, :ed25519])
    signing_input <> "." <> base64(signature)
  end

  @doc "Base64url-encodes a binary without padding."
  def base64(binary), do: Base.url_encode64(binary, padding: false)

  defp json(conn, map) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(200, Jason.encode!(map))
  end

  defp base_url(conn), do: "http://#{conn.host}:#{conn.port}"
end
