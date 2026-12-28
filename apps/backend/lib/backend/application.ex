defmodule Backend.Application do
  @moduledoc """
  Application entry point for the backend service.

  Starts `Backend.TaskSupervisor`, `Backend.Server`, the gRPC server for
  `calculator.v1.Backend` on `BACKEND_GRPC_PORT` (default 50051), and outside
  tests `Backend.Repo` and `Backend.RedisConnection`.
  """

  use Application
  require Logger

  @default_port 50_051

  @impl true
  def start(_type, _args) do
    children =
      [
        {Task.Supervisor, name: Backend.TaskSupervisor}
      ] ++
        persistence_children() ++
        [
          Backend.Server,
          {DynamicSupervisor, name: Backend.GrpcServerSupervisor, strategy: :one_for_one}
        ]

    with {:ok, pid} <-
           Supervisor.start_link(children, strategy: :one_for_one, name: Backend.Supervisor) do
      case start_grpc_server() do
        :ok ->
          {:ok, pid}

        {:error, reason} ->
          Supervisor.stop(pid)
          {:error, reason}
      end
    end
  end

  @doc "gRPC port, read at runtime from `BACKEND_GRPC_PORT` (default 50051)."
  @spec port() :: non_neg_integer()
  def port do
    case System.get_env("BACKEND_GRPC_PORT") do
      nil -> @default_port
      "" -> @default_port
      value -> String.to_integer(value)
    end
  end

  defp persistence_children do
    if test_env?() do
      []
    else
      repo = if Application.get_env(:backend, Backend.Repo), do: [Backend.Repo], else: []
      repo ++ [Backend.RedisConnection]
    end
  end

  defp start_grpc_server do
    spec =
      {GRPC.Server.Supervisor,
       servers: [Backend.Grpc.BackendServer], port: port(), start_server: true}

    case DynamicSupervisor.start_child(Backend.GrpcServerSupervisor, spec) do
      {:ok, _pid} ->
        :ok

      {:error, reason} ->
        if test_env?() do
          Logger.warning("Backend gRPC server not started on port #{port()}: #{inspect(reason)}")
          :ok
        else
          {:error, reason}
        end
    end
  end

  defp test_env? do
    Code.ensure_loaded?(Mix) and function_exported?(Mix, :env, 0) and Mix.env() == :test
  end
end
