defmodule Frontend.AuthControllerTest do
  @moduledoc """
  OIDC authorization-code flow through `Frontend.Endpoint` and
  `Frontend.AuthController`: login redirect with state and PKCE, callback
  state checking, token exchange, ID-token verification, session fields and
  logout. The provider is a local mock (no real network).
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Plug.Conn, only: [get_session: 2]

  alias Frontend.{OidcMockProvider, OidcTestHelper}

  @endpoint Frontend.Endpoint
  @moduletag timeout: 20_000
  @state "state-1"

  describe "GET /auth/login" do
    test "redirects to the authorization endpoint with state and PKCE S256" do
      provider = start_provider()
      OidcTestHelper.configure(provider)

      conn = get(build_conn(), "/auth/login")

      assert conn.status == 302
      location = redirected_to(conn)
      assert String.starts_with?(location, provider.base <> "/authorize?")

      query = location |> URI.parse() |> Map.fetch!(:query) |> URI.decode_query()

      state = get_session(conn, "oidc_state")
      verifier = get_session(conn, "oidc_code_verifier")

      assert is_binary(state) and state != ""
      assert verifier =~ ~r/\A[A-Za-z0-9_-]{43}\z/
      assert query["response_type"] == "code"
      assert query["client_id"] == OidcTestHelper.client_id()
      assert query["redirect_uri"] == provider.base <> "/auth/callback"
      assert query["scope"] == "openid profile email"
      assert query["state"] == state
      assert query["code_challenge_method"] == "S256"

      expected_challenge =
        :crypto.hash(:sha256, verifier) |> Base.url_encode64(padding: false)

      assert query["code_challenge"] == expected_challenge
      refute query["code_challenge"] == verifier
    end
  end

  describe "GET /auth/callback" do
    test "exchanges the code, verifies the ID token and stores subject, roles and id_token" do
      provider = start_provider()
      OidcTestHelper.configure(provider)

      conn =
        callback_conn()
        |> get(callback_path(%{"code" => OidcTestHelper.code(), "state" => @state}))

      assert conn.status == 302
      assert redirected_to(conn) == "/"
      assert get_session(conn, "subject") == "user-1"
      assert get_session(conn, "roles") == ["admin", "user"]
      assert is_binary(get_session(conn, "id_token"))
      assert get_session(conn, "oidc_state") == nil
      assert get_session(conn, "oidc_code_verifier") == nil

      assert_receive {:token_request, params}
      assert params["grant_type"] == "authorization_code"
      assert params["code"] == OidcTestHelper.code()
      assert params["code_verifier"] == OidcTestHelper.code_verifier()
      assert params["client_id"] == OidcTestHelper.client_id()
      assert params["client_secret"] == OidcTestHelper.client_secret()
      assert params["redirect_uri"] == provider.base <> "/auth/callback"
    end

    test "stores an empty roles list when the roles claim is absent" do
      provider = start_provider(claims: %{"sub" => "user-2"})
      OidcTestHelper.configure(provider)

      conn =
        callback_conn()
        |> get(callback_path(%{"code" => OidcTestHelper.code(), "state" => @state}))

      assert redirected_to(conn) == "/"
      assert get_session(conn, "subject") == "user-2"
      assert get_session(conn, "roles") == []
    end

    test "rejects a state that does not match the session without calling the provider" do
      provider = start_provider()
      OidcTestHelper.configure(provider)

      conn =
        callback_conn()
        |> get(callback_path(%{"code" => OidcTestHelper.code(), "state" => "forged-state"}))

      assert conn.status == 400
      assert conn.resp_body == "invalid state"
      assert get_session(conn, "subject") == nil
      assert get_session(conn, "roles") == nil
      assert get_session(conn, "id_token") == nil
      refute_received {:token_request, _params}
    end

    test "returns 401 authentication failed when the provider reports an error" do
      provider = start_provider()
      OidcTestHelper.configure(provider)

      conn = callback_conn() |> get(callback_path(%{"error" => "access_denied"}))

      assert conn.status == 401
      assert conn.resp_body == "authentication failed"
      assert get_session(conn, "subject") == nil
    end

    test "returns 400 missing authorization code when code is absent" do
      provider = start_provider()
      OidcTestHelper.configure(provider)

      conn = callback_conn() |> get(callback_path(%{"state" => @state}))

      assert conn.status == 400
      assert conn.resp_body == "missing authorization code"
      assert get_session(conn, "subject") == nil
    end

    test "returns 400 invalid state when state or the stored verifier is missing" do
      provider = start_provider()
      OidcTestHelper.configure(provider)

      no_state =
        callback_conn()
        |> get(callback_path(%{"code" => OidcTestHelper.code()}))

      assert no_state.status == 400
      assert no_state.resp_body == "invalid state"

      no_saved_state =
        build_conn()
        |> init_test_session(%{"oidc_code_verifier" => OidcTestHelper.code_verifier()})
        |> get(callback_path(%{"code" => OidcTestHelper.code(), "state" => @state}))

      assert no_saved_state.status == 400
      assert no_saved_state.resp_body == "invalid state"

      no_verifier =
        build_conn()
        |> init_test_session(%{"oidc_state" => @state})
        |> get(callback_path(%{"code" => OidcTestHelper.code(), "state" => @state}))

      assert no_verifier.status == 400
      assert no_verifier.resp_body == "invalid state"
      refute_received {:token_request, _params}
    end

    test "returns 401 authentication failed when the token endpoint rejects the exchange" do
      provider = start_provider(reject_token: true)
      OidcTestHelper.configure(provider)

      conn =
        callback_conn()
        |> get(callback_path(%{"code" => OidcTestHelper.code(), "state" => @state}))

      assert conn.status == 401
      assert conn.resp_body == "authentication failed"
      assert get_session(conn, "subject") == nil
      assert get_session(conn, "roles") == nil
      assert get_session(conn, "id_token") == nil
      assert_received {:token_request, _params}
    end

    test "returns 401 authentication failed when ID-token verification fails" do
      provider = start_provider()
      {public, _signing_key} = :crypto.generate_key(:eddsa, :ed25519)

      other_jwks = %{
        "keys" => [
          %{
            "kty" => "OKP",
            "crv" => "Ed25519",
            "kid" => "test-key",
            "alg" => "EdDSA",
            "use" => "sig",
            "x" => OidcMockProvider.base64(public)
          }
        ]
      }

      OidcTestHelper.configure(provider, jwks: other_jwks)

      conn =
        callback_conn()
        |> get(callback_path(%{"code" => OidcTestHelper.code(), "state" => @state}))

      assert conn.status == 401
      assert conn.resp_body == "authentication failed"
      assert get_session(conn, "subject") == nil
      assert get_session(conn, "id_token") == nil
    end

    test "returns 503 authentication is not configured when the client secret is missing" do
      provider = start_provider()
      OidcTestHelper.configure(provider, client_secret: "replace-me")

      conn =
        callback_conn()
        |> get(callback_path(%{"code" => OidcTestHelper.code(), "state" => @state}))

      assert conn.status == 503
      assert conn.resp_body == "authentication is not configured"
      assert get_session(conn, "subject") == nil
      refute_received {:token_request, _params}
    end
  end

  describe "GET /auth/logout" do
    test "clears the session and redirects to the end-session endpoint with id_token_hint" do
      provider = start_provider()
      OidcTestHelper.configure(provider)

      conn =
        build_conn()
        |> init_test_session(%{
          "subject" => "user-1",
          "roles" => ["user"],
          "id_token" => "id-token-1"
        })
        |> get("/auth/logout")

      assert conn.status == 302
      location = redirected_to(conn)
      assert String.starts_with?(location, provider.base <> "/logout?")

      query = location |> URI.parse() |> Map.fetch!(:query) |> URI.decode_query()

      assert query == %{
               "client_id" => OidcTestHelper.client_id(),
               "id_token_hint" => "id-token-1",
               "post_logout_redirect_uri" => provider.base <> "/"
             }

      assert get_session(conn, "subject") == nil
      assert get_session(conn, "id_token") == nil
    end

    test "redirects to /auth/login when no id_token is stored" do
      conn =
        build_conn()
        |> init_test_session(%{"subject" => "user-1", "roles" => ["user"]})
        |> get("/auth/logout")

      assert conn.status == 302
      assert redirected_to(conn) == "/auth/login"
      assert get_session(conn, "subject") == nil
    end
  end

  defp callback_conn do
    build_conn()
    |> init_test_session(%{
      "oidc_state" => @state,
      "oidc_code_verifier" => OidcTestHelper.code_verifier()
    })
  end

  defp callback_path(params) do
    "/auth/callback?" <> URI.encode_query(params)
  end

  defp start_provider(overrides \\ []) do
    OidcTestHelper.start_provider(overrides)
  end
end
