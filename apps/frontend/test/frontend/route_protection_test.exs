defmodule Frontend.RouteProtectionTest do
  @moduledoc """
  Route protection of the web UI and the JSON API (TASK-58.3).

  The session cookie is the single source of truth (E6): an anonymous request
  is rejected server-side, never by the browser (E5). The tests pin the route
  inventory of `Frontend.Router`:

  | Case | Expected |
  |------|----------|
  | `/api/*` without a session | 401 JSON |
  | LiveView `/` without a session | redirect to `/auth/login` |
  | `/api/health` without a session | 200, public |
  | state-changing request without CSRF token | rejected |

  No route requires a specific role yet, so the role guard itself is tested
  directly: a `user` is forbidden where `admin` is required.
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Plug.Conn, only: [put_req_header: 3]

  import Frontend.AuthTestHelper

  @endpoint Frontend.Endpoint

  describe "protected JSON API" do
    test "GET /api/history without a session is answered with 401" do
      conn = json_conn() |> get("/api/history")

      assert conn.status == 401
      assert json_response(conn, 401) == %{"error" => "authentication required"}
    end

    test "GET /api/results/:id without a session is answered with 401" do
      conn = json_conn() |> get("/api/results/#{Ecto.UUID.generate()}")

      assert conn.status == 401
      assert json_response(conn, 401) == %{"error" => "authentication required"}
    end

    test "POST /api/calculate without a session is answered with 401 before CSRF" do
      # Authentication runs before CSRF: an anonymous request must not be
      # answered with a CSRF error.
      conn =
        json_conn()
        |> put_req_header("content-type", "application/json")
        |> post("/api/calculate", Jason.encode!(%{"left" => "2", "operator" => "+", "right" => "3"}))

      assert conn.status == 401
      assert json_response(conn, 401) == %{"error" => "authentication required"}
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

      # Phoenix turns the plug exception into a 403 response in production.
      assert_raise Plug.CSRFProtection.InvalidCSRFTokenError, fn ->
        post(conn, "/api/calculate", Jason.encode!(%{"left" => "2", "operator" => "+", "right" => "3"}))
      end
    end

    test "the same request with a matching CSRF token passes the guard" do
      conn =
        json_authenticated_conn_with_csrf()
        |> put_req_header("content-type", "application/json")
        |> enforce_csrf()
        |> post("/api/calculate", Jason.encode!(%{"left" => "2", "operator" => "+", "right" => "3"}))

      # The request reached the controller; it was not halted by auth or CSRF.
      refute conn.status in [401, 403]
    end
  end

  describe "role guard" do
    test "a user role is forbidden where admin is required" do
      conn =
        json_authenticated_conn(roles: ["user"])
        |> Frontend.AuthGuard.require_role("admin")

      assert conn.halted
      assert conn.status == 403
      assert json_response(conn, 403) == %{"error" => "forbidden"}
    end

    test "an admin role passes the admin requirement" do
      conn =
        json_authenticated_conn(roles: ["admin", "user"])
        |> Frontend.AuthGuard.require_role("admin")

      refute conn.halted
      assert conn.status == nil
    end
  end

  defp json_conn, do: build_conn() |> put_req_header("accept", "application/json")
end
