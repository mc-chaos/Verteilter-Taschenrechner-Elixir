defmodule Frontend.Application do
  @moduledoc false
  use Application

  @doc false
  @impl true
  def start(_type, _args) do
    configure_endpoint()

    children =
      [{Phoenix.PubSub, name: Frontend.PubSub}] ++ endpoint_children()

    Supervisor.start_link(children, strategy: :one_for_one, name: Frontend.Supervisor)
  end

  # In tests the HTTP listener stays off so `mix test` does not bind the port;
  # the endpoint itself still runs, so LiveView tests can use it.
  defp endpoint_children do
    [Frontend.Endpoint]
  end

  # Runtime defaults that are not part of config/ (owned by the warden lane).
  # SECRET_KEY_BASE comes from the environment; without it a random value is
  # used, which is enough for M1 (sessions do not survive a restart).
  defp configure_endpoint do
    config = Application.get_env(:frontend, Frontend.Endpoint, [])

    config =
      config
      |> put_new_url_scheme()
      |> Keyword.put_new(:pubsub_server, Frontend.PubSub)
      |> Keyword.put_new(:live_view, signing_salt: signing_salt())
      |> Keyword.put_new(:session_signing_salt, session_signing_salt())
      |> Keyword.put_new_lazy(:secret_key_base, fn ->
        System.get_env("SECRET_KEY_BASE") || random_secret()
      end)
      |> disable_listener_in_test()

    Application.put_env(:frontend, Frontend.Endpoint, config)
  end

  # The public URL scheme defaults to https: TLS terminates in the nginx
  # sidecar and the browser speaks https. WEBUI_SCHEME keeps it configurable;
  # http restores plain-HTTP development. An explicitly configured scheme
  # always wins.
  defp put_new_url_scheme(config) do
    url = Keyword.get(config, :url) || []

    if Keyword.has_key?(url, :scheme) do
      config
    else
      scheme = System.get_env("WEBUI_SCHEME", "https")
      Keyword.put(config, :url, Keyword.put(url, :scheme, scheme))
    end
  end

  defp disable_listener_in_test(config) do
    if test_env?(), do: Keyword.put(config, :server, false), else: config
  end

  defp signing_salt do
    System.get_env("LIVE_VIEW_SIGNING_SALT") || Base.encode64(:crypto.strong_rand_bytes(8))
  end

  # Stable for the lifetime of the node: the session cookie must survive
  # requests. Without an environment value a random salt is used, so sessions
  # do not survive a restart (same behaviour as SECRET_KEY_BASE).
  defp session_signing_salt do
    System.get_env("SESSION_SIGNING_SALT") || System.get_env("LIVE_VIEW_SIGNING_SALT") ||
      Base.encode64(:crypto.strong_rand_bytes(8))
  end

  defp random_secret, do: Base.encode64(:crypto.strong_rand_bytes(48))

  defp test_env? do
    Code.ensure_loaded?(Mix) and Mix.env() == :test
  end
end
