defmodule Backend.RedisConnection do
  @moduledoc """
  Redix connection to Redis, registered as `Backend.RedisConnection`.

  Host and port come from `config :backend, :redis` with fallbacks to
  `REDIS_HOST` and `REDIS_PORT` (default `localhost:6379`).
  """

  @default_host "localhost"
  @default_port 6379

  def name, do: __MODULE__

  @doc "Starts and registers the Redix connection."
  def start_link(opts \\ []) do
    {host, port} = connection_options()
    opts = Keyword.merge([host: host, port: port, name: __MODULE__], opts)
    Redix.start_link(opts)
  end

  @doc "Child specification for the backend supervision tree."
  def child_spec(_arg) do
    %{
      id: __MODULE__,
      type: :worker,
      start: {__MODULE__, :start_link, [[]]}
    }
  end

  @doc "Runs a Redix command against the registered connection."
  @spec command([String.t()]) :: {:ok, term()} | {:error, term()}
  def command(args) when is_list(args) do
    Redix.command(__MODULE__, args)
  catch
    :exit, reason -> {:error, {:exit, reason}}
  end

  defp connection_options do
    config = Application.get_env(:backend, :redis, [])

    host =
      config[:host] || System.get_env("REDIS_HOST") || @default_host

    port =
      config[:port] || parse_port(System.get_env("REDIS_PORT")) || @default_port

    {host, port}
  end

  defp parse_port(nil), do: nil
  defp parse_port(""), do: nil

  defp parse_port(value) do
    case Integer.parse(to_string(value)) do
      {port, ""} when port > 0 -> port
      _ -> nil
    end
  end
end
