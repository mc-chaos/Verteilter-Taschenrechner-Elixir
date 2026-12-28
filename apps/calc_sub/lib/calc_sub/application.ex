defmodule CalcSub.Application do
  @moduledoc "Starts the supervised `calculator.v1.Calculator` gRPC server for subtraction."

  use Application
  require Logger

  @default_port 50053

  @impl true
  def start(_type, _args) do
    children = [
      {DynamicSupervisor, name: CalcSub.ServerSupervisor, strategy: :one_for_one}
    ]

    with {:ok, pid} <-
           Supervisor.start_link(children, strategy: :one_for_one, name: CalcSub.Supervisor) do
      case start_grpc_server() do
        :ok ->
          {:ok, pid}

        {:error, reason} ->
          Supervisor.stop(pid)
          {:error, reason}
      end
    end
  end

  @doc "gRPC port, read at runtime from `CALC_SUB_GRPC_PORT` (default 50053)."
  @spec port() :: non_neg_integer()
  def port do
    case System.get_env("CALC_SUB_GRPC_PORT") do
      nil -> @default_port
      "" -> @default_port
      value -> String.to_integer(value)
    end
  end

  defp start_grpc_server do
    spec =
      {GRPC.Server.Supervisor,
       servers: [CalcSub.Grpc.CalculatorServer], port: port(), start_server: true}

    case DynamicSupervisor.start_child(CalcSub.ServerSupervisor, spec) do
      {:ok, _pid} ->
        :ok

      {:error, reason} ->
        if test_env?() do
          Logger.warning("CalcSub gRPC server not started on port #{port()}: #{inspect(reason)}")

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
