defmodule Frontend.Router do
  @moduledoc """
  Browser routes of the web UI.
  """
  use Phoenix.Router
  import Phoenix.LiveView.Router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {Frontend.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", Frontend do
    pipe_through :browser

    live "/", CalculatorLive
  end

  scope "/api", Frontend do
    pipe_through :api

    post("/calculate", ApiController, :calculate)
    get("/results/:id", ApiController, :result)
    get("/history", ApiController, :history)
    get("/health", ApiController, :health)
  end
end
