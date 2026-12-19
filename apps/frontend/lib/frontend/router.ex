defmodule Frontend.Router do
  @moduledoc """
  Browser routes of the web UI.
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

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", Frontend do
    pipe_through :browser

    live "/", CalculatorLive
  end

  scope "/auth", Frontend do
    pipe_through :browser

    get("/login", AuthController, :login)
    get("/callback", AuthController, :callback)
    get("/logout", AuthController, :logout)
  end

  scope "/api", Frontend do
    pipe_through :api

    post("/calculate", ApiController, :calculate)
    get("/results/:id", ApiController, :result)
    get("/history", ApiController, :history)
    get("/health", ApiController, :health)
  end
end
