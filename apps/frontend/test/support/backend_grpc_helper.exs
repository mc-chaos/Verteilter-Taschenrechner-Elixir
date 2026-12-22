defmodule Frontend.BackendGrpcTestHelper do
  @moduledoc """
  Points `Frontend.BackendClient` at a backend gRPC target for one test.

  The backend gRPC server is started by `Backend.Application` in every
  environment, so its real (possibly ephemeral) port is read from ranch.
  The previous application environment and environment variables are
  restored on exit.
  """

  @env_names ["BACKEND_GRPC_HOST", "BACKEND_GRPC_PORT"]

  @doc "Targets the backend gRPC server running in this test node."
  def use_local_backend do
    configure(host: "127.0.0.1", port: :ranch.get_port(inspect(Backend.Grpc.Endpoint)))
  end

  @doc "Targets a port nobody listens on so the connection fails."
  def use_unreachable_backend do
    configure(host: "127.0.0.1", port: closed_port())
  end

  defp closed_port do
    {:ok, socket} = :gen_tcp.listen(0, [:binary, active: false])
    {:ok, port} = :inet.port(socket)
    :ok = :gen_tcp.close(socket)
    port
  end

  defp configure(value) do
    previous_config = Application.get_env(:frontend, :backend_grpc)
    previous_env = for name <- @env_names, do: {name, System.get_env(name)}

    Application.put_env(:frontend, :backend_grpc, value)
    for name <- @env_names, do: System.delete_env(name)

    ExUnit.Callbacks.on_exit(fn ->
      restore(:frontend, :backend_grpc, previous_config)
      for {name, env_value} <- previous_env, do: restore_env(name, env_value)
    end)

    :ok
  end

  defp restore(app, key, nil), do: Application.delete_env(app, key)
  defp restore(app, key, value), do: Application.put_env(app, key, value)

  defp restore_env(name, nil), do: System.delete_env(name)
  defp restore_env(name, value), do: System.put_env(name, value)
end
