defmodule Frontend.Endpoint do
  @moduledoc """
  Phoenix endpoint for the frontend.

  Reads runtime configuration from `config :frontend, Frontend.Endpoint`
  (server, HTTP port, URL, `secret_key_base`, LiveView signing salt), serves
  the LiveView socket `/live`, the vendor assets and the signed session
  cookie `_frontend_key`.
  """

  use Phoenix.Endpoint, otp_app: :frontend

  @min_signing_salt_bytes 8
  @placeholder "replace-me"

  socket("/live", Phoenix.LiveView.Socket,
    websocket: [connect_info: [session: {__MODULE__, :session_options, []}]]
  )

  plug(Plug.Static,
    at: "/vendor/phoenix_live_view",
    from: {:phoenix_live_view, "priv/static"},
    only: ~w(phoenix_live_view.min.js)
  )

  plug(Plug.Static,
    at: "/vendor/phoenix",
    from: {:phoenix, "priv/static"},
    only: ~w(phoenix.min.js)
  )

  plug(Plug.RequestId)
  plug(Plug.Telemetry, event_prefix: [:phoenix, :endpoint])

  plug(Plug.Parsers,
    parsers: [:urlencoded, :multipart, :json],
    pass: ["*/*"],
    json_decoder: Jason
  )

  plug(Plug.MethodOverride)
  plug(Plug.Head)
  plug(Frontend.Session)
  plug(Frontend.Router)

  @doc """
  Runtime session options for the signed cookie `_frontend_key`.

  The cookie is `SameSite=Lax`, `HttpOnly` and `Secure` when the configured
  public URL uses HTTPS. The signing salt comes from the runtime endpoint
  configuration (`:session_signing_salt`, `session: [signing_salt: ...]` or
  `live_view: [signing_salt: ...]`).
  """
  @spec session_options() :: keyword()
  def session_options do
    config = endpoint_config()
    url = Keyword.get(config, :url, [])
    scheme = to_string(url_value(url, :scheme) || System.get_env("WEBUI_SCHEME") || "http")

    [
      store: :cookie,
      key: "_frontend_key",
      signing_salt: signing_salt(config),
      same_site: "Lax",
      http_only: true,
      secure: scheme == "https"
    ]
  end

  @doc """
  Allows the LiveView websocket origin from the configured public host plus
  `localhost` and `127.0.0.1` on the configured UI scheme and port.
  """
  @spec origin_allowed?(URI.t()) :: boolean()
  def origin_allowed?(%URI{} = origin) do
    config = endpoint_config()
    url = Keyword.get(config, :url, [])
    scheme = to_string(url_value(url, :scheme) || System.get_env("WEBUI_SCHEME") || "http")
    host = to_string(url_value(url, :host) || System.get_env("PHX_HOST") || "localhost")
    port = url_value(url, :port) || parse_port(System.get_env("WEBUI_PORT"))

    origin.scheme == scheme and
      origin.port == port and
      origin.host in [host, "localhost", "127.0.0.1"]
  end

  def origin_allowed?(_origin), do: false

  defp endpoint_config do
    case Application.get_env(:frontend, __MODULE__, []) do
      list when is_list(list) -> list
      map when is_map(map) -> Map.to_list(map)
      _ -> []
    end
  end

  defp parse_port(nil), do: nil

  defp parse_port(value) do
    case Integer.parse(to_string(value)) do
      {port, ""} when port > 0 -> port
      _ -> nil
    end
  end

  @doc """
  Resolves and validates the session/LiveView signing salt.

  Raises when no salt is configured, when the placeholder `replace-me` is
  used, or when the salt is shorter than #{@min_signing_salt_bytes} bytes.
  """
  @spec signing_salt!(keyword() | map()) :: String.t()
  def signing_salt!(config) when is_list(config) do
    config
    |> resolve_signing_salt()
    |> validate_signing_salt!()
  end

  def signing_salt!(config) when is_map(config), do: signing_salt!(Map.to_list(config))
  def signing_salt!(_config), do: validate_signing_salt!(nil)

  defp signing_salt(config), do: signing_salt!(config)

  defp resolve_signing_salt(config) do
    Keyword.get(config, :session_signing_salt) ||
      nested_salt(Keyword.get(config, :session)) ||
      nested_salt(Keyword.get(config, :live_view)) ||
      env("SESSION_SIGNING_SALT") ||
      env("LIVE_VIEW_SIGNING_SALT")
  end

  defp validate_signing_salt!(salt) when is_binary(salt) do
    trimmed = String.trim(salt)

    cond do
      trimmed == "" ->
        raise ArgumentError,
              "LiveView signing salt is required: set LIVE_VIEW_SIGNING_SALT " <>
                "to at least #{@min_signing_salt_bytes} bytes"

      trimmed == @placeholder ->
        raise ArgumentError,
              "LiveView signing salt must not be the placeholder #{@placeholder}: " <>
                "set LIVE_VIEW_SIGNING_SALT to at least #{@min_signing_salt_bytes} bytes"

      byte_size(salt) < @min_signing_salt_bytes ->
        raise ArgumentError,
              "LiveView signing salt must be at least #{@min_signing_salt_bytes} bytes " <>
                "(got #{byte_size(salt)} bytes)"

      true ->
        salt
    end
  end

  defp validate_signing_salt!(_other) do
    raise ArgumentError,
          "LiveView signing salt is required: set LIVE_VIEW_SIGNING_SALT " <>
            "to at least #{@min_signing_salt_bytes} bytes"
  end

  defp nested_salt(session) when is_list(session), do: Keyword.get(session, :signing_salt)
  defp nested_salt(session) when is_map(session), do: Map.get(session, :signing_salt)
  defp nested_salt(_session), do: nil

  defp url_value(url, key) when is_list(url), do: Keyword.get(url, key)
  defp url_value(url, key) when is_map(url), do: Map.get(url, key)
  defp url_value(_url, _key), do: nil

  defp env(name) do
    case System.get_env(name) do
      nil -> nil
      "" -> nil
      value -> value
    end
  end
end
