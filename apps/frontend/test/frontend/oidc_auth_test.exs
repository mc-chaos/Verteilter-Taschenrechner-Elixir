defmodule Frontend.OidcMockProvider do
  @moduledoc false
  # Minimal OpenID Connect provider for the auth controller tests.
  #
  # It serves a discovery document, a JWKS and a token endpoint on an
  # ephemeral port, so the OIDC client is exercised end to end without a
  # running Rauthy. The ID token is signed with a throwaway RSA key that is
  # also published through the JWKS endpoint.

  import Plug.Conn

  def init(opts), do: Map.new(opts)

  def call(conn, opts) do
    case {conn.method, conn.request_path} do
      {"GET", "/.well-known/openid-configuration"} -> json(conn, discovery(conn))
      {"GET", "/jwks"} -> json(conn, jwks(opts))
      {"POST", "/token"} -> token(conn, opts)
      {"GET", "/authorize"} -> send_resp(conn, 200, "authorize")
      {"GET", "/logout"} -> send_resp(conn, 200, "logout")
      _ -> send_resp(conn, 404, "not found")
    end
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

  defp jwks(opts) do
    {_fields, public_map} = opts.jwk |> JOSE.JWK.to_public() |> JOSE.JWK.to_map()
    %{"keys" => [public_map]}
  end

  defp token(conn, opts) do
    {:ok, body, conn} = read_body(conn)
    params = URI.decode_query(body)

    if params["code"] == opts.code and params["code_verifier"] == opts.code_verifier do
      json(conn, %{
        "access_token" => "access-token",
        "token_type" => "Bearer",
        "id_token" => id_token(opts)
      })
    else
      send_resp(conn, 400, "invalid code or verifier")
    end
  end

  defp id_token(opts) do
    claims =
      Map.merge(
        %{"aud" => opts.client_id, "exp" => System.system_time(:second) + 300},
        opts.claims
      )

    {_jwt, jws} = JOSE.JWT.sign(opts.jwk, %{"alg" => "RS256", "typ" => "JWT"}, claims)
    {_fields, jwt} = JOSE.JWS.compact(jws)
    jwt
  end

  defp json(conn, map) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(200, Jason.encode!(map))
  end

  defp base_url(conn), do: "http://#{conn.host}:#{conn.port}"
end

defmodule Frontend.OidcAuthTest do
  @moduledoc """
  OIDC login flow of the frontend: state and PKCE on the login redirect, state
  checking and claim handling in the callback, the runtime session salt and
  the port-derived redirect URI.

  The provider is a local mock (see `Frontend.OidcMockProvider`), so no
  Rauthy instance is needed.
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Plug.Conn, only: [get_session: 2]

  alias Frontend.{Endpoint, Oidc}

  @endpoint Endpoint
  @client_id "frontend-test-client"
  @client_secret "frontend-test-secret"
  @code "authorization-code"
  @code_verifier "pkce-verifier"
  @oidc_env ["RAUTHY_DISCOVERY_URI", "RAUTHY_CLIENT_ID", "RAUTHY_CLIENT_SECRET"]

  setup do
    previous = Map.new(@oidc_env, &{&1, System.get_env(&1)})

    on_exit(fn ->
      Enum.each(previous, fn
        {name, nil} -> System.delete_env(name)
        {name, value} -> System.put_env(name, value)
      end)
    end)

    :ok
  end

  test "login redirect carries the session state and a PKCE S256 challenge" do
    base = start_provider(%{})

    conn = get(build_conn(), "/auth/login")

    assert redirected_to(conn) =~ base <> "/authorize"
    query = conn |> redirected_to() |> URI.parse() |> Map.fetch!(:query) |> URI.decode_query()

    state = get_session(conn, "oidc_state")
    verifier = get_session(conn, "oidc_code_verifier")

    assert is_binary(state) and state != ""
    assert query["state"] == state
    assert query["code_challenge_method"] == "S256"

    expected_challenge = :crypto.hash(:sha256, verifier) |> Base.url_encode64(padding: false)
    assert query["code_challenge"] == expected_challenge
    refute query["code_challenge"] == verifier
  end

  test "callback rejects a state that does not match the session and sets no session" do
    conn =
      build_conn()
      |> init_test_session(%{
        "oidc_state" => "expected-state",
        "oidc_code_verifier" => @code_verifier
      })
      |> get("/auth/callback?code=#{@code}&state=forged-state")

    assert conn.status == 401
    assert conn.resp_body =~ "invalid state"
    # The session itself is readable, so the nil checks below are meaningful.
    assert get_session(conn, "oidc_state") == "expected-state"
    assert get_session(conn, "subject") == nil
    assert get_session(conn, "roles") == nil
    assert get_session(conn, "id_token") == nil
  end

  test "callback stores subject, the roles claim and the ID token" do
    start_provider(%{"sub" => "user-1", "roles" => ["admin", "user"]})

    conn =
      build_conn()
      |> init_test_session(%{"oidc_state" => "state-1", "oidc_code_verifier" => @code_verifier})
      |> get("/auth/callback?code=#{@code}&state=state-1")

    assert redirected_to(conn) == "/"
    assert get_session(conn, "subject") == "user-1"
    assert get_session(conn, "roles") == ["admin", "user"]
    assert is_binary(get_session(conn, "id_token"))
    assert get_session(conn, "oidc_state") == nil
    assert get_session(conn, "oidc_code_verifier") == nil
  end

  test "callback stores an empty roles list when the claim is absent" do
    start_provider(%{"sub" => "user-2"})

    conn =
      build_conn()
      |> init_test_session(%{"oidc_state" => "state-2", "oidc_code_verifier" => @code_verifier})
      |> get("/auth/callback?code=#{@code}&state=state-2")

    assert redirected_to(conn) == "/"
    assert get_session(conn, "subject") == "user-2"
    assert get_session(conn, "roles") == []
  end

  test "session signing salt comes from the runtime configuration" do
    previous = Application.get_env(:frontend, Endpoint, [])
    marker = "runtime-salt-#{System.unique_integer([:positive])}"

    Application.put_env(:frontend, Endpoint, Keyword.put(previous, :session_signing_salt, marker))

    on_exit(fn -> Application.put_env(:frontend, Endpoint, previous) end)

    options = Endpoint.session_options()

    assert options[:signing_salt] == marker
    refute options[:signing_salt] == "m1-frontend-session"
  end

  test "redirect URI follows the configured UI port" do
    previous_endpoint = Application.get_env(:frontend, Endpoint, [])
    previous_rauthy = Application.get_env(:frontend, :rauthy)
    previous_redirect = System.get_env("RAUTHY_REDIRECT_URI")

    Application.put_env(
      :frontend,
      Endpoint,
      Keyword.put(previous_endpoint, :url, host: "localhost", port: 4321)
    )

    Application.put_env(:frontend, :rauthy, [])
    System.delete_env("RAUTHY_REDIRECT_URI")

    on_exit(fn ->
      Application.put_env(:frontend, Endpoint, previous_endpoint)

      if previous_rauthy,
        do: Application.put_env(:frontend, :rauthy, previous_rauthy),
        else: Application.delete_env(:frontend, :rauthy)

      if previous_redirect, do: System.put_env("RAUTHY_REDIRECT_URI", previous_redirect)
    end)

    assert Oidc.redirect_uri() == "http://localhost:4321/auth/callback"
  end

  defp start_provider(claims) do
    jwk = JOSE.JWK.generate_key({:rsa, 2048})
    ref = :"oidc_mock_#{System.unique_integer([:positive])}"

    {:ok, _pid} =
      Plug.Cowboy.http(
        Frontend.OidcMockProvider,
        [
          jwk: jwk,
          claims: claims,
          client_id: @client_id,
          code: @code,
          code_verifier: @code_verifier
        ],
        port: 0,
        ref: ref
      )

    on_exit(fn -> Plug.Cowboy.shutdown(ref) end)

    base = "http://localhost:#{:ranch.get_port(ref)}"
    System.put_env("RAUTHY_DISCOVERY_URI", base <> "/.well-known/openid-configuration")
    System.put_env("RAUTHY_CLIENT_ID", @client_id)
    System.put_env("RAUTHY_CLIENT_SECRET", @client_secret)
    base
  end
end
