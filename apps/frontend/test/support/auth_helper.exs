defmodule Frontend.AuthTestHelper do
  @moduledoc """
  Authenticated connections for the frontend tests.

  The signed session cookie is the single source of truth, so a test
  authenticates the same way the OIDC callback does: it puts `subject` and
  `roles` into the test session. For state-changing requests the CSRF token
  is put into the session and the `x-csrf-token` header, matching what
  `protect_from_forgery` compares.
  """

  import Phoenix.ConnTest
  import Plug.Conn

  @subject "test-user"
  @roles ["user"]

  def subject, do: @subject
  def roles, do: @roles

  @doc "A browser connection with an authenticated session."
  def authenticated_conn(opts \\ []) do
    build_conn()
    |> init_test_session(session(opts))
  end

  @doc "A JSON connection without a session."
  def json_conn do
    build_conn()
    |> put_req_header("accept", "application/json")
  end

  @doc "A JSON API connection with an authenticated session."
  def json_authenticated_conn(opts \\ []) do
    authenticated_conn(opts)
    |> put_req_header("accept", "application/json")
  end

  @doc "A browser connection with an authenticated session and a CSRF token."
  def authenticated_conn_with_csrf(opts \\ []) do
    authenticated_conn(opts)
    |> put_csrf_token()
  end

  @doc "A JSON API connection with an authenticated session and a CSRF token."
  def json_authenticated_conn_with_csrf(opts \\ []) do
    json_authenticated_conn(opts)
    |> put_csrf_token()
  end

  @doc """
  Puts a matching CSRF token into the session and the request header.

  The session stores the unmasked state, the header carries the masked token,
  exactly as Phoenix' form helpers and `protect_from_forgery` expect.
  """
  def put_csrf_token(conn) do
    masked = Plug.CSRFProtection.get_csrf_token()
    state = Plug.CSRFProtection.dump_state()

    conn
    |> put_session("_csrf_token", state)
    |> put_req_header("x-csrf-token", masked)
  end

  @doc """
  Re-enables CSRF verification for this request.

  `Phoenix.ConnTest.build_conn/0` marks every test request with
  `:plug_skip_csrf_protection`, so a test that wants to prove the CSRF guard
  must clear that flag explicitly.
  """
  def enforce_csrf(conn), do: put_private(conn, :plug_skip_csrf_protection, false)

  @doc "The session map an authenticated request carries."
  def session(opts \\ []) do
    %{
      "subject" => Keyword.get(opts, :subject, @subject),
      "roles" => Keyword.get(opts, :roles, @roles)
    }
  end
end
