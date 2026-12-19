defmodule Frontend.AuthController do
  @moduledoc """
  Browser login, callback and logout against Rauthy.

  The session only carries the verified subject, the roles claim and the ID
  token used as logout hint. The authorization code flow uses state and PKCE
  (S256); the state and verifier live in the session between the two requests.
  """

  use Phoenix.Controller, formats: [:html]

  alias Frontend.Oidc

  @doc "GET /auth/login - redirects to Rauthy with state and PKCE."
  def login(conn, _params) do
    state = random_token()
    verifier = random_token()

    conn =
      conn
      |> put_session("oidc_state", state)
      |> put_session("oidc_code_verifier", verifier)

    case Oidc.authorization_uri(state, code_challenge(verifier)) do
      {:ok, uri} -> redirect(conn, external: uri)
      {:error, reason} -> fail(conn, :service_unavailable, reason)
    end
  end

  @doc "GET /auth/callback - checks state, exchanges the code, stores claims."
  def callback(conn, %{"code" => code, "state" => state}) do
    expected = get_session(conn, "oidc_state")
    verifier = get_session(conn, "oidc_code_verifier")

    cond do
      not secure_compare(expected, state) ->
        fail(conn, :unauthorized, "invalid state")

      not Oidc.configured?() ->
        fail(conn, :service_unavailable, "OIDC client is not configured")

      true ->
        exchange(conn, code, verifier)
    end
  end

  def callback(conn, %{"error" => error}) do
    fail(conn, :unauthorized, "authorization failed: #{error}")
  end

  def callback(conn, _params), do: fail(conn, :bad_request, "missing code or state")

  @doc "GET /auth/logout - clears the session and ends Rauthy's session."
  def logout(conn, _params) do
    hint = get_session(conn, "id_token")

    conn =
      conn
      |> clear_session()
      |> configure_session(drop: true)

    case Oidc.end_session_uri(hint) do
      {:ok, uri} -> redirect(conn, external: uri)
      {:error, _reason} -> redirect(conn, to: "/")
    end
  end

  defp exchange(conn, code, verifier) do
    with {:ok, tokens} <- Oidc.fetch_tokens(code, verifier),
         {:ok, claims} <- Oidc.verify(tokens["id_token"]) do
      conn
      |> configure_session(renew: true)
      |> delete_session("oidc_state")
      |> delete_session("oidc_code_verifier")
      |> put_session("subject", claims["sub"])
      |> put_session("roles", roles(claims))
      |> put_session("id_token", tokens["id_token"])
      |> redirect(to: "/")
    else
      {:error, reason} -> fail(conn, :unauthorized, reason)
    end
  end

  # E5: roles come from the `roles` claim of the verified ID token.
  defp roles(claims) do
    case claims["roles"] do
      roles when is_list(roles) -> Enum.filter(roles, &is_binary/1)
      _ -> []
    end
  end

  defp random_token, do: Base.url_encode64(:crypto.strong_rand_bytes(32), padding: false)

  defp code_challenge(verifier) do
    :sha256
    |> :crypto.hash(verifier)
    |> Base.url_encode64(padding: false)
  end

  defp secure_compare(a, b)
       when is_binary(a) and is_binary(b) and byte_size(a) == byte_size(b) do
    Plug.Crypto.secure_compare(a, b)
  end

  defp secure_compare(_a, _b), do: false

  defp fail(conn, status, reason) do
    conn
    |> put_status(status)
    |> text("Authentication error: #{inspect(reason)}")
  end
end
