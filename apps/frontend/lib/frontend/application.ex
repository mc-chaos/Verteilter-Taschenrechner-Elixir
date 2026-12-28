defmodule Frontend.Application do
  @moduledoc """
  Application entry point for the frontend service.

  Starts `Frontend.PubSub` and `Frontend.Endpoint`. The endpoint reads its
  server, HTTP port, URL, secret key base and LiveView signing salt from
  `config/runtime.exs` (`config :frontend, Frontend.Endpoint`).
  """

  use Application

  @impl true
  def start(_type, _args) do
    configure_endpoint()
    Frontend.Telemetry.setup()

    children = [
      {Phoenix.PubSub, name: Frontend.PubSub},
      Frontend.Endpoint
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Frontend.Supervisor)
  end

  defp configure_endpoint do
    config =
      case Application.get_env(:frontend, Frontend.Endpoint, []) do
        list when is_list(list) -> list
        _ -> []
      end

    config =
      config
      |> Keyword.put_new(:pubsub_server, Frontend.PubSub)
      |> Keyword.put_new(:check_origin, {Frontend.Endpoint, :origin_allowed?, []})
      |> normalize_secret_key_base()

    Application.put_env(:frontend, Frontend.Endpoint, config)
  end

  # Plug.Session's cookie store requires at least 64 bytes. Real deployments
  # provide a long SECRET_KEY_BASE; the placeholder used in local dev/test is
  # derived deterministically so the session works without weakening cookie
  # verification.
  defp normalize_secret_key_base(config) do
    case Keyword.get(config, :secret_key_base) do
      secret when is_binary(secret) and byte_size(secret) >= 64 ->
        config

      secret ->
        derived =
          :crypto.hash(:sha512, to_string(secret || ""))
          |> Base.encode64()

        Keyword.put(config, :secret_key_base, derived)
    end
  end
end
