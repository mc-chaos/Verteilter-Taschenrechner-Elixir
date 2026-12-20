defmodule Frontend.Router do
  @moduledoc """
  Browser routes and JSON API of the web UI.

  ## Route inventory (TASK-58.3)

  Protection is enforced server-side from the session cookie (E6); roles are
  read from the verified `roles` claim (E5). "Authenticated" means a session
  with `subject`; "public" means no session is required.

  | Route                     | Method | Protection                          |
  |---------------------------|--------|-------------------------------------|
  | `/`                       | GET    | protected (LiveView, redirects to `/auth/login`) |
  | `/auth/login`             | GET    | public (starts the OIDC flow)        |
  | `/auth/callback`          | GET    | public (OIDC callback, state + PKCE) |
  | `/auth/logout`            | GET    | public (drops the session)           |
  | `/auth/oidc-discovery`    | GET    | public (OIDC discovery document for the frontend client) |
  | `/api/calculate`          | POST   | protected + CSRF                    |
  | `/api/results/:id`        | GET    | protected                           |
  | `/api/history`            | GET    | protected                           |
  | `/api/health`             | GET    | public (liveness)                   |

  No route currently requires a specific role; `Frontend.AuthGuard.require_role/2`
  is the server-side guard for when one does.
  """
  use Phoenix.Router
  import Phoenix.LiveView.Router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_query_params
    plug Frontend.Locale
    plug :put_trace_id
    plug :fetch_live_flash
    plug :put_root_layout, html: {Frontend.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  # The trace ID of the request that rendered the page stays in the session,
  # so later LiveView requests of the same tab keep the same trace ID.
  defp put_trace_id(conn, _opts) do
    trace_id = conn.assigns[:trace_id] || Frontend.Trace.current_trace_id()
    put_session(conn, "trace_id", trace_id)
  end

  # Public JSON routes: no session content is read and no CSRF token needed.
  pipeline :api do
    plug :accepts, ["json"]
    plug :fetch_session
  end

  # Cookie-authenticated JSON routes (E6). Authentication runs before CSRF,
  # so an anonymous request gets 401 instead of a CSRF error.
  pipeline :api_authenticated do
    plug :require_authenticated
    plug :protect_from_forgery
  end

  defp require_authenticated(conn, _opts), do: Frontend.AuthGuard.require_authenticated(conn, [])

  scope "/" do
    pipe_through :browser

    live_session :authenticated, on_mount: [{Frontend.AuthGuard, :require_authenticated}] do
      live "/", Frontend.CalculatorLive
    end
  end

  scope "/auth", Frontend do
    pipe_through :browser

    get("/login", AuthController, :login)
    get("/callback", AuthController, :callback)
    get("/logout", AuthController, :logout)
    get("/oidc-discovery", OidcDiscoveryController, :show)
  end

  scope "/api", Frontend do
    pipe_through [:api, :api_authenticated]

    post("/calculate", ApiController, :calculate)
    get("/results/:id", ApiController, :result)
    get("/history", ApiController, :history)
  end

  scope "/api", Frontend do
    pipe_through :api

    get("/health", ApiController, :health)
  end
end
