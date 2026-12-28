defmodule Frontend.Oidc do
  @moduledoc """
  OIDC client configuration and helpers for Rauthy.

  Reads `config :frontend, Frontend.Oidc` (issuer, client ID, client secret,
  exact redirect URI). The authorization endpoint defaults to Rauthy's
  `/oidc/authorize` under the issuer, the token endpoint to `/oidc/token`,
  the end-session endpoint to `/oidc/logout` and JWKS to `/oidc/certs`.
  Discovery-free defaults keep the node bootable without the IdP; tests can
  override the endpoints or provide a static `:jwks` map.
  """

  @code_verifier_bytes 32
  @state_bytes 32
  @clock_skew_seconds 0
  @placeholder_secret "replace-me"

  @type claims :: map()

  @doc "OIDC configuration as a keyword list."
  @spec config() :: keyword()
  def config do
    case Application.get_env(:frontend, __MODULE__, []) do
      map when is_map(map) -> Map.to_list(map)
      list when is_list(list) -> list
      _ -> []
    end
  end

  @doc "Configured issuer."
  @spec issuer() :: String.t()
  def issuer do
    case get(:issuer) do
      value when is_binary(value) and value != "" -> String.trim_trailing(value, "/")
      _ -> default_issuer()
    end
  end

  @doc "Configured OIDC client ID."
  @spec client_id() :: String.t()
  def client_id, do: to_string(get(:client_id) || "")

  @doc "Configured OIDC client secret (never log this value)."
  @spec client_secret() :: String.t()
  def client_secret, do: to_string(get(:client_secret) || "")

  @doc "True when a usable client secret is configured."
  @spec client_secret_configured?() :: boolean()
  def client_secret_configured? do
    secret_value = client_secret()
    secret_value not in [nil, "", @placeholder_secret]
  end

  @doc """
  Exact redirect URI. Uses the configured `:redirect_uri` when present;
  otherwise derives `<scheme>://<host>:<port>/auth/callback` from the
  endpoint URL.
  """
  @spec redirect_uri() :: String.t()
  def redirect_uri do
    case get(:redirect_uri) do
      value when is_binary(value) and value != "" -> value
      _ -> endpoint_base_url() <> "/auth/callback"
    end
  end

  @doc "Authorization endpoint of the identity provider."
  @spec authorization_endpoint() :: String.t()
  def authorization_endpoint,
    do: endpoint(:authorization_endpoint, "authorization_endpoint", "/oidc/authorize")

  @doc "Token endpoint of the identity provider."
  @spec token_endpoint() :: String.t()
  def token_endpoint, do: endpoint(:token_endpoint, "token_endpoint", "/oidc/token")

  @doc "End-session endpoint of the identity provider."
  @spec end_session_endpoint() :: String.t()
  def end_session_endpoint,
    do: endpoint(:end_session_endpoint, "end_session_endpoint", "/oidc/logout")

  @doc "JWKS endpoint of the identity provider."
  @spec jwks_uri() :: String.t()
  def jwks_uri do
    configured =
      get(:jwks_uri) ||
        discovery_value("jwks_uri")

    case configured do
      value when is_binary(value) and value != "" -> value
      _ -> issuer() <> "/oidc/certs"
    end
  end

  @doc "Generates a random PKCE code verifier (43 URL-safe characters)."
  @spec generate_code_verifier() :: String.t()
  def generate_code_verifier do
    @code_verifier_bytes
    |> :crypto.strong_rand_bytes()
    |> Base.url_encode64(padding: false)
  end

  @doc "Generates a random OIDC state value."
  @spec generate_state() :: String.t()
  def generate_state do
    @state_bytes
    |> :crypto.strong_rand_bytes()
    |> Base.url_encode64(padding: false)
  end

  @doc "Computes the S256 PKCE code challenge for a verifier."
  @spec pkce_challenge(String.t()) :: String.t()
  def pkce_challenge(verifier) when is_binary(verifier) do
    :crypto.hash(:sha256, verifier)
    |> Base.url_encode64(padding: false)
  end

  @doc """
  Builds the authorization URI with state and PKCE (S256).

  Accepts the `code_challenge` as second argument, or a keyword/map with
  `:code_challenge` or `:code_verifier`.
  """
  @spec authorization_uri(String.t(), String.t() | keyword() | map()) :: String.t()
  def authorization_uri(state, code_challenge) when is_binary(code_challenge) do
    build_authorization_uri(state, code_challenge)
  end

  def authorization_uri(state, opts) when is_list(opts) or is_map(opts) do
    challenge =
      fetch_opt(opts, :code_challenge) ||
        case fetch_opt(opts, :code_verifier) do
          verifier when is_binary(verifier) -> pkce_challenge(verifier)
          _ -> ""
        end

    build_authorization_uri(state, to_string(challenge))
  end

  @doc """
  Exchanges an authorization code together with the PKCE verifier at the
  token endpoint.

  Returns `{:ok, tokens}` where `tokens` is the decoded token response map
  (containing `"id_token"`), or `{:error, reason}`.
  """
  @spec exchange_code(String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def exchange_code(code, code_verifier) when is_binary(code) and is_binary(code_verifier) do
    cond do
      not client_secret_configured?() ->
        {:error, :client_secret_missing}

      issuer() == "" ->
        {:error, :not_configured}

      true ->
        body =
          URI.encode_query(%{
            "grant_type" => "authorization_code",
            "code" => code,
            "redirect_uri" => redirect_uri(),
            "client_id" => client_id(),
            "client_secret" => client_secret(),
            "code_verifier" => code_verifier
          })

        case http_post_form(token_endpoint(), body) do
          {:ok, %{} = tokens} ->
            if is_binary(tokens["id_token"]) and tokens["id_token"] != "" do
              {:ok, tokens}
            else
              {:error, :missing_id_token}
            end

          {:error, reason} ->
            {:error, reason}
        end
    end
  end

  def exchange_code(_code, _verifier), do: {:error, :invalid_request}

  @doc "Alias for `exchange_code/2`."
  @spec token_exchange(String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def token_exchange(code, code_verifier), do: exchange_code(code, code_verifier)

  @doc "Alias for `exchange_code/2`."
  @spec token(String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def token(code, code_verifier), do: exchange_code(code, code_verifier)

  @doc """
  Verifies an ID token (signature, issuer, audience, expiry and subject).

  Returns `{:ok, claims}` with the decoded claim map (string keys) or
  `{:error, reason}`.
  """
  @spec verify(String.t(), keyword()) :: {:ok, claims()} | {:error, term()}
  def verify(id_token, opts \\ [])

  def verify(id_token, opts) when is_binary(id_token) do
    with [_header, _payload, _signature] = parts <- String.split(id_token, "."),
         {:ok, header} <- decode_json_segment(Enum.at(parts, 0)),
         {:ok, claims} <- decode_json_segment(Enum.at(parts, 1)),
         {:ok, signature} <- decode_segment(Enum.at(parts, 2)),
         :ok <- validate_algorithm(header),
         {:ok, keys} <- fetch_keys(opts),
         :ok <- verify_signature(header, signing_input(parts), signature, keys),
         :ok <- validate_claims(claims) do
      {:ok, claims}
    else
      {:error, reason} -> {:error, reason}
      _ -> {:error, :invalid_token}
    end
  end

  def verify(_id_token, _opts), do: {:error, :invalid_token}

  @doc """
  Builds the Rauthy end-session URI. The stored ID token is passed as
  `id_token_hint`; the post-logout redirect returns to the public origin.
  """
  @spec end_session_uri(String.t() | nil) :: String.t()
  def end_session_uri(id_token \\ nil) do
    base = end_session_endpoint()

    params =
      %{
        "client_id" => client_id(),
        "post_logout_redirect_uri" => post_logout_redirect_uri()
      }
      |> maybe_put("id_token_hint", presence(id_token))
      |> Enum.reject(fn {_key, value} -> value in [nil, ""] end)
      |> Map.new()

    case params do
      empty when map_size(empty) == 0 -> base
      _ -> base <> "?" <> URI.encode_query(params)
    end
  end

  defp build_authorization_uri(state, code_challenge) do
    params = %{
      "response_type" => "code",
      "client_id" => client_id(),
      "redirect_uri" => redirect_uri(),
      "scope" => "openid profile email",
      "state" => to_string(state),
      "code_challenge" => code_challenge,
      "code_challenge_method" => "S256"
    }

    authorization_endpoint() <> "?" <> URI.encode_query(params)
  end

  defp post_logout_redirect_uri do
    case get(:post_logout_redirect_uri) do
      value when is_binary(value) and value != "" -> value
      _ -> endpoint_base_url() <> "/"
    end
  end

  defp endpoint_base_url do
    endpoint = Application.get_env(:frontend, Frontend.Endpoint, [])

    url =
      cond do
        is_list(endpoint) -> Keyword.get(endpoint, :url, [])
        is_map(endpoint) -> Map.get(endpoint, :url, [])
        true -> []
      end

    scheme = to_string(url[:scheme] || get_env("WEBUI_SCHEME") || "http")
    host = to_string(get_env("PHX_HOST") || url[:host] || "localhost")
    port = url[:port] || parse_port(get_env("WEBUI_PORT"))

    if port do
      "#{scheme}://#{host}:#{port}"
    else
      "#{scheme}://#{host}"
    end
  end

  defp default_issuer do
    endpoint_base_url() <> "/auth/v1"
  end

  defp endpoint(config_key, discovery_key, suffix) do
    configured = get(config_key) || discovery_value(discovery_key)

    case configured do
      value when is_binary(value) and value != "" ->
        value

      _ ->
        case issuer() do
          "" -> ""
          base -> base <> suffix
        end
    end
  end

  defp discovery_value(key) do
    case discovery() do
      %{^key => value} when is_binary(value) and value != "" -> value
      _ -> nil
    end
  end

  defp discovery do
    issuer = issuer()

    if issuer == "" do
      %{}
    else
      cache_key = {__MODULE__, :discovery, issuer}

      case :persistent_term.get(cache_key, nil) do
        nil ->
          case http_get_json(issuer <> "/.well-known/openid-configuration") do
            {:ok, %{} = document} ->
              :persistent_term.put(cache_key, document)
              document

            _ ->
              %{}
          end

        document ->
          document
      end
    end
  end

  defp fetch_keys(opts) do
    static =
      fetch_opt(opts, :jwks) ||
        get(:jwks)

    cond do
      is_map(static) ->
        case static["keys"] || static[:keys] do
          keys when is_list(keys) -> {:ok, keys}
          _ -> {:error, :invalid_jwks}
        end

      is_list(static) ->
        {:ok, static}

      is_binary(static) ->
        decode_jwks(static)

      true ->
        uri = fetch_opt(opts, :jwks_uri) || jwks_uri()

        case http_get_json(uri) do
          {:ok, %{"keys" => keys}} when is_list(keys) -> {:ok, keys}
          {:ok, _other} -> {:error, :invalid_jwks}
          {:error, reason} -> {:error, reason}
        end
    end
  end

  defp decode_jwks(json) when is_binary(json) do
    case Jason.decode(json) do
      {:ok, %{"keys" => keys}} when is_list(keys) -> {:ok, keys}
      {:ok, keys} when is_list(keys) -> {:ok, keys}
      _ -> {:error, :invalid_jwks}
    end
  end

  defp validate_algorithm(%{"alg" => alg}) when alg in ["EdDSA", "RS256", "ES256"], do: :ok
  defp validate_algorithm(%{"alg" => "none"}), do: {:error, :unsupported_algorithm}
  defp validate_algorithm(_header), do: {:error, :unsupported_algorithm}

  defp verify_signature(header, signing_input, signature, keys) do
    kid = header["kid"]
    alg = header["alg"]

    candidates =
      keys
      |> Enum.filter(&is_map/1)
      |> Enum.filter(fn key ->
        is_nil(kid) or key["kid"] == kid or is_nil(key["kid"])
      end)
      |> Enum.filter(&compatible_key?(&1, alg))

    result =
      Enum.find_value(candidates, false, fn key ->
        verify_with_key(alg, signing_input, signature, key)
      end)

    if result do
      :ok
    else
      {:error, :invalid_signature}
    end
  end

  defp compatible_key?(%{"kty" => "OKP", "crv" => "Ed25519"}, "EdDSA"), do: true
  defp compatible_key?(%{"kty" => "RSA"}, "RS256"), do: true
  defp compatible_key?(%{"kty" => "EC", "crv" => "P-256"}, "ES256"), do: true
  defp compatible_key?(_key, _alg), do: false

  defp verify_with_key("EdDSA", signing_input, signature, %{"x" => x}) when is_binary(x) do
    with {:ok, public_key} <- decode_segment(x),
         true <- byte_size(public_key) == 32 do
      :crypto.verify(:eddsa, :none, signing_input, signature, [public_key, :ed25519])
    else
      _ -> false
    end
  rescue
    _ -> false
  catch
    _, _ -> false
  end

  defp verify_with_key("RS256", signing_input, signature, %{"n" => n, "e" => e}) do
    with {:ok, modulus} <- decode_segment(n),
         {:ok, exponent} <- decode_segment(e) do
      key = {:RSAPublicKey, :binary.decode_unsigned(modulus), :binary.decode_unsigned(exponent)}
      :public_key.verify(signing_input, :sha256, signature, key)
    else
      _ -> false
    end
  rescue
    _ -> false
  catch
    _, _ -> false
  end

  defp verify_with_key("ES256", signing_input, signature, %{"x" => x, "y" => y}) do
    with {:ok, x_bytes} <- decode_segment(x),
         {:ok, y_bytes} <- decode_segment(y),
         true <- byte_size(x_bytes) == 32 and byte_size(y_bytes) == 32 do
      point = <<4, x_bytes::binary, y_bytes::binary>>
      key = {{:ECPoint, point}, {:namedCurve, :secp256r1}}
      :public_key.verify(signing_input, :sha256, :der, signature, key)
    else
      _ -> false
    end
  rescue
    _ -> false
  catch
    _, _ -> false
  end

  defp verify_with_key(_alg, _input, _sig, _key), do: false

  defp validate_claims(claims) do
    now = System.system_time(:second)

    with :ok <- validate_issuer(claims["iss"]),
         :ok <- validate_audience(claims["aud"]),
         :ok <- validate_expiry(claims["exp"], now),
         :ok <- validate_not_before(claims["nbf"], now),
         :ok <- validate_subject(claims["sub"]) do
      :ok
    end
  end

  defp validate_issuer(iss) when is_binary(iss) do
    if String.trim_trailing(iss, "/") == issuer(), do: :ok, else: {:error, :invalid_issuer}
  end

  defp validate_issuer(_iss), do: {:error, :invalid_issuer}

  defp validate_audience(aud) when is_binary(aud) do
    if aud == client_id(), do: :ok, else: {:error, :invalid_audience}
  end

  defp validate_audience(aud) when is_list(aud) do
    if client_id() in aud, do: :ok, else: {:error, :invalid_audience}
  end

  defp validate_audience(_aud), do: {:error, :invalid_audience}

  defp validate_expiry(exp, now) when is_number(exp) do
    if exp > now - @clock_skew_seconds, do: :ok, else: {:error, :token_expired}
  end

  defp validate_expiry(_exp, _now), do: {:error, :token_expired}

  defp validate_not_before(nbf, now) when is_number(nbf) do
    if nbf <= now + @clock_skew_seconds, do: :ok, else: {:error, :token_not_yet_valid}
  end

  defp validate_not_before(_nbf, _now), do: :ok

  defp validate_subject(sub) when is_binary(sub) and sub != "", do: :ok
  defp validate_subject(_sub), do: {:error, :missing_subject}

  defp signing_input([header, payload, _signature]), do: header <> "." <> payload

  defp decode_json_segment(segment) do
    with {:ok, binary} <- decode_segment(segment),
         {:ok, %{} = map} <- Jason.decode(binary) do
      {:ok, map}
    else
      _ -> {:error, :invalid_token}
    end
  end

  defp decode_segment(segment) when is_binary(segment) do
    case Base.url_decode64(segment, padding: false) do
      {:ok, binary} -> {:ok, binary}
      :error -> decode_padded(segment)
    end
  end

  defp decode_segment(_segment), do: :error

  defp decode_padded(segment) do
    case Base.url_decode64(segment, padding: true) do
      {:ok, binary} -> {:ok, binary}
      :error -> :error
    end
  end

  defp http_get_json(url) do
    request = {String.to_charlist(url), [{~c"accept", ~c"application/json"}]}

    case :httpc.request(:get, request, http_options(url), body_format: :binary) do
      {:ok, {{_, status, _}, _headers, body}} when status in 200..299 ->
        case Jason.decode(body) do
          {:ok, decoded} -> {:ok, decoded}
          _ -> {:error, :invalid_json}
        end

      {:ok, {{_, status, _}, _headers, _body}} ->
        {:error, {:http_status, status}}

      {:error, reason} ->
        {:error, {:http_error, reason}}
    end
  rescue
    error -> {:error, {:http_error, Exception.message(error)}}
  catch
    kind, reason -> {:error, {:http_error, {kind, reason}}}
  end

  defp http_post_form(url, body) do
    headers = [
      {~c"accept", ~c"application/json"},
      {~c"content-type", ~c"application/x-www-form-urlencoded"}
    ]

    request =
      {String.to_charlist(url), headers, ~c"application/x-www-form-urlencoded",
       String.to_charlist(body)}

    case :httpc.request(:post, request, http_options(url), body_format: :binary) do
      {:ok, {{_, status, _}, _headers, response_body}} when status in 200..299 ->
        case Jason.decode(response_body) do
          {:ok, %{} = decoded} -> {:ok, decoded}
          _ -> {:error, :invalid_token_response}
        end

      {:ok, {{_, status, _}, _headers, _response_body}} ->
        {:error, {:token_exchange_failed, status}}

      {:error, reason} ->
        {:error, {:token_exchange_failed, reason}}
    end
  rescue
    error -> {:error, {:token_exchange_failed, Exception.message(error)}}
  catch
    kind, reason -> {:error, {:token_exchange_failed, {kind, reason}}}
  end

  defp http_options(url) do
    options = [timeout: 5_000, connect_timeout: 2_000, autoredirect: false]

    if String.starts_with?(url, "https://") do
      ssl_options = [
        verify: :verify_peer,
        cacerts: :public_key.cacerts_get(),
        depth: 3,
        customize_hostname_check: [match_fun: :public_key.pkix_verify_hostname_match_fun(:https)]
      ]

      Keyword.put(options, :ssl, ssl_options)
    else
      options
    end
  end

  defp get(key) do
    config()
    |> fetch_kv(key)
    |> presence()
  end

  defp fetch_opt(opts, key) when is_list(opts) do
    opts
    |> fetch_kv(key)
    |> presence()
  end

  defp fetch_opt(opts, key) when is_map(opts) do
    opts
    |> fetch_kv(key)
    |> presence()
  end

  defp fetch_opt(_opts, _key), do: nil

  # Accepts keyword lists and maps with atom or string keys. Keyword.get/2
  # raises on binary keys, so lookups must handle both key types explicitly.
  defp fetch_kv(data, key) when is_list(data) do
    string_key = to_string(key)

    Enum.find_value(data, fn
      {^key, value} -> {:ok, value}
      {^string_key, value} -> {:ok, value}
      _ -> nil
    end)
    |> unwrap_fetch()
  end

  defp fetch_kv(data, key) when is_map(data) do
    case Map.fetch(data, key) do
      {:ok, value} ->
        value

      :error ->
        Map.get(data, to_string(key))
    end
  end

  defp unwrap_fetch({:ok, value}), do: value
  defp unwrap_fetch(_other), do: nil

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, _key, ""), do: map
  defp maybe_put(map, key, value), do: Map.put(map, key, value)

  defp presence(nil), do: nil
  defp presence(""), do: nil
  defp presence(value), do: value

  defp get_env(name) do
    case System.get_env(name) do
      nil -> nil
      "" -> nil
      value -> value
    end
  end

  defp parse_port(nil), do: nil

  defp parse_port(value) do
    case Integer.parse(to_string(value)) do
      {port, ""} when port > 0 -> port
      _ -> nil
    end
  end
end
