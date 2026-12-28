defmodule Frontend.Application do
  @moduledoc "Application entry point for the frontend service."
  use Application

  @impl true
  def start(_type, _args) do
    Supervisor.start_link([], strategy: :one_for_one)
  end
end
