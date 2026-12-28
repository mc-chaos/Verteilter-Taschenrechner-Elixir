defmodule Frontend.RouteProtectionTest do
  @moduledoc """
  Route protection of the web UI and the JSON API.

  The signed session cookie is the single source of truth: anonymous requests
  are rejected server-side. The tests pin the route inventory of
  `Frontend.Router`:

  | Case | Expected |
  |------|----------|
  | `/api/*` without a session | 401 JSON |
  | LiveView `/` without a session | redirect to `/auth/login` |
  | `/api/health` without a session | 200, public |
  | state-changing request without CSRF token | rejected |
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Plug.Conn, only: [put_req_header: 3]

  import Frontend.AuthTestHelper
  import Frontend.BackendTestHelper

  @endpoint Frontend.Endpoint

  setup do
    use_local_backend()
    reset_stores()
    :ok
  end

  describe "protected JSON API" do
    test "GET /api/history without a session is answered with 401" do
      conn = json_conn() |> get("/api/history")

      assert conn.status == 401
      assert json_response(conn, 401) == %{"error" => "unauthorized"}
    end

    test "GET /api/results/:id without a session is answered with 401" do
      conn = json_conn() |> get("/api/results/#{Ecto.UUID.generate()}")

      assert conn.status == 401
      assert json_response(conn, 401) == %{"error" => "unauthorized"}
    end

    test "POST /api/calculate without a session is answered with 401 before CSRF" do
      conn =
        json_conn()
        |> put_req_header("content-type", "application/json")
        |> enforce_csrf()
        |> post(
          "/api/calculate",
          Jason.encode!(%{"left" => "2", "operator" => "+", "right" => "3"})
        )

      assert conn.status == 401
      assert json_response(conn, 401) == %{"error" => "unauthorized"}
    end
  end

  describe "public routes" do
    test "GET /api/health stays public without a session" do
      conn = json_conn() |> get("/api/health")

      assert conn.status == 200
      assert json_response(conn, 200) == %{"status" => "ok"}
    end
  end

  describe "protected LiveView" do
    test "GET / without a session redirects to /auth/login" do
      conn = get(build_conn(), "/")

      assert conn.status == 302
      assert redirected_to(conn) == "/auth/login"
    end
  end

  describe "CSRF protection" do
    test "an authenticated state-changing request without the CSRF token is rejected" do
      conn =
        json_authenticated_conn()
        |> put_req_header("content-type", "application/json")
        |> enforce_csrf()

      assert_raise Plug.CSRFProtection.InvalidCSRFTokenError, fn ->
        post(
          conn,
          "/api/calculate",
          Jason.encode!(%{"left" => "2", "operator" => "+", "right" => "3"})
        )
      end
    end

    test "the same request with a matching CSRF token reaches the controller" do
      conn =
        json_authenticated_conn_with_csrf()
        |> put_req_header("content-type", "application/json")
        |> enforce_csrf()
        |> post(
          "/api/calculate",
          Jason.encode!(%{"left" => "abc", "operator" => "+", "right" => "3"})
        )

      assert conn.status == 400
      assert json_response(conn, 400) == %{"error" => "left must be an integer"}
    end
  end
end
