defmodule CalcAdd.Application do
  @moduledoc false

  use Application

  @default_port 50052

  @impl true
  def start(_type, _args) do
    children = [
      {GRPC.Server.Supervisor, endpoint: CalcAdd.Grpc.Endpoint, port: port(), start_server: true}
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: CalcAdd.Supervisor)
  end

  @doc false
  def port do
    case System.get_env("CALC_ADD_GRPC_PORT") do
      nil ->
        @default_port

      value ->
        case Integer.parse(value) do
          {port, ""} when port > 0 -> port
          _ -> @default_port
        end
    end
  end
end
