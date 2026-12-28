defmodule Frontend.OidcTest do
  @moduledoc """
  Unit and integration tests of `Frontend.Oidc`: PKCE S256, authorization and
  end-session URIs, configuration defaults, discovery fallback, token
  exchange and ID-token verification shape (EdDSA with static or discovered
  JWKS). The identity provider is a local mock (no network).
  """

  use ExUnit.Case, async: false

  alias Frontend.{Oidc, OidcMockProvider, OidcTestHelper}

  @moduletag timeout: 20_000

  describe "PKCE and state generation" do
    test "pkce_challenge/1 matches the RFC 7636 S256 example" do
      verifier = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"

      assert Oidc.pkce_challenge(verifier) ==
               "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"
    end

    test "code verifier and state are 43 URL-safe characters and differ per call" do
      verifier = Oidc.generate_code_verifier()
      state = Oidc.generate_state()

      assert verifier =~ ~r/\A[A-Za-z0-9_-]{43}\z/
      assert state =~ ~r/\A[A-Za-z0-9_-]{43}\z/
      refute verifier == Oidc.generate_code_verifier()
      refute state == Oidc.generate_state()
      refute verifier == state
    end
  end

  describe "authorization_uri/2" do
    test "carries state, PKCE S256, client, exact redirect URI and scope" do
      verify_config(config_jwks(), authorization_endpoint: "http://issuer.test/oidc/authorize")
      verifier = "pkce-verifier"

      uri = Oidc.authorization_uri("state-1", Oidc.pkce_challenge(verifier))

      assert String.starts_with?(uri, "http://issuer.test/oidc/authorize?")

      query =
        uri
        |> URI.parse()
        |> Map.fetch!(:query)
        |> URI.decode_query()

      assert query == %{
               "response_type" => "code",
               "client_id" => "client-1",
               "redirect_uri" => "http://app.test/auth/callback",
               "scope" => "openid profile email",
               "state" => "state-1",
               "code_challenge" => Oidc.pkce_challenge(verifier),
               "code_challenge_method" => "S256"
             }

      from_verifier = Oidc.authorization_uri("state-1", code_verifier: verifier)
      assert from_verifier == uri
    end
  end

  describe "configuration" do
    test "derives issuer, redirect URI and endpoints from the endpoint URL" do
      put_endpoint_url(scheme: "http", host: "localhost", port: 4321)
      OidcTestHelper.put_config([])

      assert Oidc.issuer() == "http://localhost:4321/auth/v1"
      assert Oidc.redirect_uri() == "http://localhost:4321/auth/callback"
      assert Oidc.authorization_endpoint() == "http://localhost:4321/auth/v1/oidc/authorize"
      assert Oidc.token_endpoint() == "http://localhost:4321/auth/v1/oidc/token"
      assert Oidc.end_session_endpoint() == "http://localhost:4321/auth/v1/oidc/logout"
      assert Oidc.jwks_uri() == "http://localhost:4321/auth/v1/oidc/certs"
      assert Oidc.client_id() == ""
      assert Oidc.client_secret() == ""
      refute Oidc.client_secret_configured?()
    end

    test "trims a trailing issuer slash and honors explicit configuration" do
      OidcTestHelper.put_config(
        issuer: "http://idp.test/",
        client_id: "client-9",
        client_secret: "example-secret",
        redirect_uri: "http://app.test/auth/callback",
        authorization_endpoint: "http://idp.test/authorize",
        token_endpoint: "http://idp.test/token",
        end_session_endpoint: "http://idp.test/logout",
        jwks_uri: "http://idp.test/certs",
        post_logout_redirect_uri: "http://app.test/"
      )

      assert Oidc.issuer() == "http://idp.test"
      assert Oidc.client_id() == "client-9"
      assert Oidc.client_secret() == "example-secret"
      assert Oidc.client_secret_configured?()
      assert Oidc.redirect_uri() == "http://app.test/auth/callback"
      assert Oidc.authorization_endpoint() == "http://idp.test/authorize"
      assert Oidc.token_endpoint() == "http://idp.test/token"
      assert Oidc.end_session_endpoint() == "http://idp.test/logout"
      assert Oidc.jwks_uri() == "http://idp.test/certs"
    end

    test "treats the placeholder client secret as not configured" do
      for secret <- ["", "replace-me"] do
        OidcTestHelper.put_config(
          issuer: "http://idp.test",
          client_id: "client-1",
          client_secret: secret
        )

        refute Oidc.client_secret_configured?()
      end
    end
  end

  describe "end_session_uri/1" do
    test "includes client_id, post-logout redirect and optional id_token_hint" do
      OidcTestHelper.put_config(
        issuer: "http://idp.test",
        client_id: "client-1",
        end_session_endpoint: "http://idp.test/oidc/logout",
        post_logout_redirect_uri: "http://app.test/"
      )

      uri = Oidc.end_session_uri("id-token-1")
      assert String.starts_with?(uri, "http://idp.test/oidc/logout?")

      query = uri |> URI.parse() |> Map.fetch!(:query) |> URI.decode_query()

      assert query == %{
               "client_id" => "client-1",
               "post_logout_redirect_uri" => "http://app.test/",
               "id_token_hint" => "id-token-1"
             }

      for no_hint <- [nil, ""] do
        without_hint = Oidc.end_session_uri(no_hint)

        assert without_hint |> URI.parse() |> Map.fetch!(:query) |> URI.decode_query() == %{
                 "client_id" => "client-1",
                 "post_logout_redirect_uri" => "http://app.test/"
               }
      end
    end
  end

  describe "discovery and token exchange" do
    test "resolves endpoints and JWKS through the OpenID discovery document" do
      provider = start_provider()

      OidcTestHelper.put_config(
        issuer: provider.base,
        client_id: OidcTestHelper.client_id(),
        client_secret: OidcTestHelper.example_secret(),
        redirect_uri: provider.base <> "/auth/callback"
      )

      assert Oidc.authorization_endpoint() == provider.base <> "/authorize"
      assert Oidc.token_endpoint() == provider.base <> "/token"
      assert Oidc.end_session_endpoint() == provider.base <> "/logout"
      assert Oidc.jwks_uri() == provider.base <> "/jwks"

      claims = valid_claims(%{"iss" => provider.base, "aud" => OidcTestHelper.client_id()})
      {_public, signing_key} = provider.signing_pair
      jwt = OidcMockProvider.sign(claims, signing_key)

      assert {:ok, decoded} = Oidc.verify(jwt)
      assert decoded["sub"] == "user-1"
      assert decoded["aud"] == OidcTestHelper.client_id()
    end

    test "exchange_code/2 posts the authorization code and PKCE verifier" do
      provider = start_provider()
      OidcTestHelper.configure(provider)

      assert {:ok, %{"id_token" => id_token}} =
               Oidc.exchange_code(OidcTestHelper.code(), OidcTestHelper.code_verifier())

      assert is_binary(id_token)
      assert_receive {:token_request, params}

      assert params["grant_type"] == "authorization_code"
      assert params["code"] == OidcTestHelper.code()
      assert params["code_verifier"] == OidcTestHelper.code_verifier()
      assert params["client_id"] == OidcTestHelper.client_id()
      assert params["client_secret"] == OidcTestHelper.client_secret()
      assert params["redirect_uri"] == provider.base <> "/auth/callback"
    end

    test "exchange_code/2 fails without a configured client secret" do
      OidcTestHelper.put_config(
        issuer: "http://idp.test",
        client_id: "client-1",
        client_secret: "replace-me"
      )

      assert Oidc.exchange_code("code", "verifier") == {:error, :client_secret_missing}
      assert Oidc.exchange_code(nil, "verifier") == {:error, :invalid_request}
    end
  end

  describe "verify/2" do
    test "uses the configured static JWKS when no options are given" do
      {signing_key, jwks} = new_key()
      verify_config(jwks)
      jwt = OidcMockProvider.sign(valid_claims(), signing_key)

      assert {:ok, %{"sub" => "user-1"}} = Oidc.verify(jwt)
    end

    test "accepts a valid EdDSA token and returns the claims" do
      {signing_key, jwks} = new_key()
      verify_config(jwks)
      claims = valid_claims()
      jwt = OidcMockProvider.sign(claims, signing_key)

      assert {:ok, decoded} = Oidc.verify(jwt, jwks: jwks)
      assert decoded["sub"] == "user-1"
      assert decoded["iss"] == "http://issuer.test"
      assert decoded["aud"] == "client-1"
      assert decoded["roles"] == ["admin"]
    end

    test "accepts a trailing slash in the issuer and an audience list" do
      {signing_key, jwks} = new_key()
      verify_config(jwks)

      claims =
        valid_claims(%{"iss" => "http://issuer.test/", "aud" => ["other", "client-1"]})

      assert {:ok, decoded} = Oidc.verify(OidcMockProvider.sign(claims, signing_key), jwks: jwks)
      assert decoded["sub"] == "user-1"
    end

    test "accepts a JWKS supplied as a JSON string" do
      {signing_key, jwks} = new_key()
      verify_config(jwks)

      assert {:ok, %{"sub" => "user-1"}} =
               Oidc.verify(OidcMockProvider.sign(valid_claims(), signing_key),
                 jwks: Jason.encode!(jwks)
               )
    end

    test "rejects a tampered payload and a different signing key" do
      {signing_key, jwks} = new_key()
      verify_config(jwks)
      jwt = OidcMockProvider.sign(valid_claims(), signing_key)
      [header, _payload, signature] = String.split(jwt, ".")

      tampered =
        header <>
          "." <>
          OidcMockProvider.base64(Jason.encode!(valid_claims(%{"sub" => "attacker"}))) <>
          "." <> signature

      assert Oidc.verify(tampered, jwks: jwks) == {:error, :invalid_signature}

      {other_key, _other_jwks} = new_key()
      other_jwt = OidcMockProvider.sign(valid_claims(), other_key)
      assert Oidc.verify(other_jwt, jwks: jwks) == {:error, :invalid_signature}
    end

    test "rejects a token with an unknown key id" do
      {signing_key, jwks} = new_key()
      verify_config(jwks)

      jwt =
        OidcMockProvider.sign(valid_claims(), signing_key, %{"kid" => "another-key"})

      assert Oidc.verify(jwt, jwks: jwks) == {:error, :invalid_signature}
    end

    test "rejects alg none and unsupported algorithms" do
      {signing_key, jwks} = new_key()
      verify_config(jwks)

      unsigned =
        OidcMockProvider.base64(Jason.encode!(%{"alg" => "none"})) <>
          "." <>
          OidcMockProvider.base64(Jason.encode!(valid_claims())) <>
          "." <> OidcMockProvider.base64("signature")

      assert Oidc.verify(unsigned, jwks: jwks) == {:error, :unsupported_algorithm}

      hs = OidcMockProvider.sign(valid_claims(), signing_key, %{"alg" => "HS256"})
      assert Oidc.verify(hs, jwks: jwks) == {:error, :unsupported_algorithm}
    end

    test "rejects expired tokens, future nbf, wrong issuer and wrong audience" do
      {signing_key, jwks} = new_key()
      verify_config(jwks)
      now = System.system_time(:second)

      expired =
        OidcMockProvider.sign(valid_claims(%{"exp" => now - 10}), signing_key)

      assert Oidc.verify(expired, jwks: jwks) == {:error, :token_expired}

      not_yet =
        OidcMockProvider.sign(
          valid_claims(%{"nbf" => now + 60}),
          signing_key
        )

      assert Oidc.verify(not_yet, jwks: jwks) == {:error, :token_not_yet_valid}

      valid_nbf =
        OidcMockProvider.sign(
          valid_claims(%{"nbf" => now - 10}),
          signing_key
        )

      assert {:ok, _claims} = Oidc.verify(valid_nbf, jwks: jwks)

      wrong_issuer =
        OidcMockProvider.sign(valid_claims(%{"iss" => "http://other.test"}), signing_key)

      assert Oidc.verify(wrong_issuer, jwks: jwks) == {:error, :invalid_issuer}

      wrong_audience =
        OidcMockProvider.sign(valid_claims(%{"aud" => "other-client"}), signing_key)

      assert Oidc.verify(wrong_audience, jwks: jwks) == {:error, :invalid_audience}

      wrong_audience_list =
        OidcMockProvider.sign(valid_claims(%{"aud" => ["other-client"]}), signing_key)

      assert Oidc.verify(wrong_audience_list, jwks: jwks) == {:error, :invalid_audience}
    end

    test "rejects a missing subject and malformed tokens" do
      {signing_key, jwks} = new_key()
      verify_config(jwks)

      for bad_subject <- [nil, ""] do
        jwt =
          OidcMockProvider.sign(valid_claims(%{"sub" => bad_subject}), signing_key)

        assert Oidc.verify(jwt, jwks: jwks) == {:error, :missing_subject}
      end

      assert Oidc.verify("not-a-token", jwks: jwks) == {:error, :invalid_token}
      assert Oidc.verify("not.base64!", jwks: jwks) == {:error, :invalid_token}
      assert Oidc.verify(nil, jwks: jwks) == {:error, :invalid_token}
      assert Oidc.verify(123, jwks: jwks) == {:error, :invalid_token}
    end
  end

  defp new_key do
    {public, signing_key} = :crypto.generate_key(:eddsa, :ed25519)

    jwks = %{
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

    {signing_key, jwks}
  end

  defp config_jwks do
    {_signing_key, jwks} = new_key()
    jwks
  end

  defp verify_config(jwks, overrides \\ []) do
    OidcTestHelper.put_config(
      Keyword.merge(
        [
          issuer: "http://issuer.test",
          client_id: "client-1",
          client_secret: "example-secret-1",
          redirect_uri: "http://app.test/auth/callback",
          jwks: jwks
        ],
        overrides
      )
    )
  end

  defp valid_claims(overrides \\ %{}) do
    now = System.system_time(:second)

    Map.merge(
      %{
        "iss" => "http://issuer.test",
        "aud" => "client-1",
        "sub" => "user-1",
        "iat" => now,
        "exp" => now + 300,
        "roles" => ["admin"]
      },
      overrides
    )
  end

  defp start_provider(overrides \\ []) do
    OidcTestHelper.start_provider(overrides)
  end

  defp put_endpoint_url(url) do
    previous = Application.get_env(:frontend, Frontend.Endpoint, [])
    current = if is_map(previous), do: Map.to_list(previous), else: previous

    Application.put_env(:frontend, Frontend.Endpoint, Keyword.put(current, :url, url))

    ExUnit.Callbacks.on_exit(fn ->
      case previous do
        nil -> Application.delete_env(:frontend, Frontend.Endpoint)
        value -> Application.put_env(:frontend, Frontend.Endpoint, value)
      end
    end)
  end
end
