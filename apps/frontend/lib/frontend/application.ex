defmodule Frontend.Application do
  @moduledoc """
  Application entry point for the frontend service.

  Starts `Frontend.PubSub` and `Frontend.Endpoint`. The endpoint reads its
  server, HTTP port, URL, secret key base and LiveView signing salt from
  `config/runtime.exs` (`config :frontend, Frontend.Endpoint`).
  """

  use Application

  @min_secret_key_base_bytes 64
  @placeholder "replace-me"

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
      |> validate_secrets!()

    Application.put_env(:frontend, Frontend.Endpoint, config)
  end

  # Fail closed on missing, placeholder or too-short secrets instead of
  # deriving session keys from a weak value.
  defp validate_secrets!(config) do
    validate_secret_key_base!(Keyword.get(config, :secret_key_base))
    Frontend.Endpoint.signing_salt!(config)
    config
  end

  defp validate_secret_key_base!(secret) when is_binary(secret) do
    trimmed = String.trim(secret)

    cond do
      trimmed == "" ->
        raise ArgumentError,
              "SECRET_KEY_BASE is required: set a random value of at least 64 bytes"

      trimmed == @placeholder ->
        raise ArgumentError,
              "SECRET_KEY_BASE must not be the placeholder #{@placeholder}: " <>
                "set a random value of at least 64 bytes"

      byte_size(secret) < @min_secret_key_base_bytes ->
        raise ArgumentError,
              "SECRET_KEY_BASE must be at least #{@min_secret_key_base_bytes} bytes " <>
                "(got #{byte_size(secret)} bytes)"

      true ->
        :ok
    end
  end

  defp validate_secret_key_base!(nil) do
    raise ArgumentError,
          "SECRET_KEY_BASE is required: set a random value of at least 64 bytes"
  end

  defp validate_secret_key_base!(_other) do
    raise ArgumentError, "SECRET_KEY_BASE must be a string of at least 64 bytes"
  end
end
