defmodule Frontend.Router do
  @moduledoc """
  Frontend router and route inventory.

  Public routes:

  - `GET /auth/login`, `GET /auth/callback`, `GET /auth/logout`
  - `GET /api/health` (liveness of the web node, no authentication)

  Protected routes (session cookie required):

  - `GET /` (LiveView; `Frontend.AuthGuard` redirects to `/auth/login`)
  - `POST /api/calculate` (401 before CSRF when anonymous)
  - `GET /api/results/:id`
  - `GET /api/history`

  No route currently requires a specific role.
  """

  use Phoenix.Router
  import Phoenix.LiveView.Router

  pipeline :browser do
    plug(:accepts, ["html"])
    plug(:fetch_session)
    plug(:fetch_live_flash)
    plug(:put_root_layout, html: {Frontend.Layouts, :root})
    plug(Frontend.Locale)
    plug(Frontend.Trace)
    plug(:protect_from_forgery)
    plug(:put_secure_browser_headers)
  end

  pipeline :public_api do
    plug(:accepts, ["json"])
    plug(:fetch_session)
  end

  pipeline :api do
    plug(:accepts, ["json"])
    plug(:fetch_session)
    plug(Frontend.AuthGuard, :require_authenticated)
    plug(:protect_from_forgery)
  end

  scope "/auth", Frontend do
    pipe_through(:browser)

    get("/login", AuthController, :login)
    get("/callback", AuthController, :callback)
    get("/logout", AuthController, :logout)
  end

  scope "/api", Frontend do
    pipe_through(:public_api)

    get("/health", ApiController, :health)
  end

  scope "/api", Frontend do
    pipe_through(:api)

    post("/calculate", ApiController, :calculate)
    get("/results/:id", ApiController, :result)
    get("/history", ApiController, :history)
  end

  scope "/", Frontend do
    pipe_through(:browser)

    live_session :authenticated,
      on_mount: [{Frontend.AuthGuard, :require_authenticated}],
      layout: {Frontend.Layouts, :app} do
      live("/", CalculatorLive, :index)
    end
  end
end
