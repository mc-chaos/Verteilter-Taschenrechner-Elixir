defmodule Frontend.AuthController do
  @moduledoc """
  OIDC authorization-code flow with PKCE (S256) against Rauthy.

  `/auth/login` stores a random state and PKCE code verifier in the session
  and redirects to the authorization endpoint. `/auth/callback` checks the
  state in constant time, exchanges the code, verifies the ID token and
  stores `subject`, `roles` and `id_token` in a renewed session.
  `/auth/logout` drops the session and redirects to Rauthy's end-session
  endpoint with the ID token as `id_token_hint`.
  """

  use Phoenix.Controller, formats: [:html]

  alias Frontend.Oidc

  @spec login(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def login(conn, _params) do
    state = Oidc.generate_state()
    verifier = Oidc.generate_code_verifier()
    challenge = Oidc.pkce_challenge(verifier)
    url = Oidc.authorization_uri(state, challenge)

    conn
    |> put_session("oidc_state", state)
    |> put_session("oidc_code_verifier", verifier)
    |> redirect(external: url)
  end

  @spec callback(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def callback(conn, params) do
    code = param(params, "code")
    state = param(params, "state")
    error = param(params, "error")
    saved_state = get_session(conn, "oidc_state")
    verifier = get_session(conn, "oidc_code_verifier")
    conn = delete_temp_state(conn)

    cond do
      is_binary(error) and error != "" ->
        auth_failure(conn, 401, "authentication failed")

      not present?(code) ->
        auth_failure(conn, 400, "missing authorization code")

      not present?(state) or not present?(saved_state) ->
        auth_failure(conn, 400, "invalid state")

      not secure_compare(state, saved_state) ->
        auth_failure(conn, 400, "invalid state")

      not present?(verifier) ->
        auth_failure(conn, 400, "invalid state")

      true ->
        complete_callback(conn, code, verifier)
    end
  end

  @spec logout(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def logout(conn, _params) do
    id_token_value = get_session(conn, "id_token")

    conn =
      conn
      |> clear_session()
      |> configure_session(drop: true)

    if present?(id_token_value) do
      redirect(conn, external: Oidc.end_session_uri(id_token_value))
    else
      redirect(conn, to: "/auth/login")
    end
  end

  defp complete_callback(conn, code, verifier) do
    case Oidc.exchange_code(code, verifier) do
      {:ok, tokens} ->
        id_token = tokens["id_token"] || tokens[:id_token]

        case Oidc.verify(id_token) do
          {:ok, claims} ->
            subject = claims["sub"]
            roles = normalize_roles(claims["roles"])

            conn
            |> clear_session()
            |> configure_session(renew: true)
            |> put_session("subject", subject)
            |> put_session("roles", roles)
            |> put_session("id_token", id_token)
            |> redirect(to: "/")

          {:error, _reason} ->
            auth_failure(conn, 401, "authentication failed")
        end

      {:error, :client_secret_missing} ->
        auth_failure(conn, 503, "authentication is not configured")

      {:error, _reason} ->
        auth_failure(conn, 401, "authentication failed")
    end
  end

  defp delete_temp_state(conn) do
    conn
    |> delete_session("oidc_state")
    |> delete_session("oidc_code_verifier")
  end

  defp normalize_roles(roles) when is_list(roles) do
    roles
    |> Enum.filter(&is_binary/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp normalize_roles(role) when is_binary(role) and role != "", do: [role]
  defp normalize_roles(_roles), do: []

  defp secure_compare(a, b) when is_binary(a) and is_binary(b) and byte_size(a) == byte_size(b) do
    Plug.Crypto.secure_compare(a, b)
  end

  defp secure_compare(_a, _b), do: false

  defp param(params, key) when is_map(params) do
    case Map.fetch(params, key) do
      {:ok, value} ->
        value

      :error ->
        Map.get(params, String.to_atom(key))
    end
  end

  defp param(_params, _key), do: nil

  defp present?(value) when is_binary(value), do: value != ""
  defp present?(_value), do: false

  defp auth_failure(conn, status, message) do
    conn
    |> put_resp_content_type("text/plain")
    |> send_resp(status, message)
  end
end
