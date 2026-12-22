defmodule Backend.Application do
  @moduledoc false
  use Application

  @default_grpc_port 50051

  @doc false
  @impl true
  def start(_type, _args) do
    Backend.Metrics.start_provider()
    Backend.Metrics.setup()

    children =
      [
        {Task.Supervisor, name: Backend.TaskSupervisor},
        Backend.Server
      ] ++ infrastructure_children() ++ grpc_children()

    Supervisor.start_link(children, strategy: :one_for_one, name: Backend.Supervisor)
  end

  # The gRPC server is the frontend's port into this node (ADR-0011). It runs
  # in every environment, including tests, so the in-process stub can reach
  # it on a known port.
  defp grpc_children do
    [
      {GRPC.Server.Supervisor,
       endpoint: Backend.Grpc.Endpoint, port: grpc_port(), start_server: true}
    ]
  end

  @doc false
  def grpc_port do
    case System.get_env("BACKEND_GRPC_PORT") do
      nil ->
        @default_grpc_port

      value ->
        case Integer.parse(value) do
          {port, ""} when port > 0 -> port
          _ -> @default_grpc_port
        end
    end
  end

  # The Repo and the Redis connection are not started in the test environment:
  # unit tests must run without PostgreSQL or Redis. Integration tests start
  # them explicitly (TASK-9).
  defp infrastructure_children do
    if test_env?() do
      []
    else
      [Backend.Repo, {Redix, redix_options()}]
    end
  end

  defp redix_options do
    redis = Application.get_env(:backend, :redis, [])

    [
      host: redis[:host] || "localhost",
      port: redis[:port] || 6379,
      name: Backend.RedisConnection
    ]
  end

  defp test_env? do
    Code.ensure_loaded?(Mix) and Mix.env() == :test
  end
end
