defmodule Backend.GrpcClientTest.Server do
  @moduledoc false

  use GRPC.Server, service: Calculator.V1.Calculator.Service

  # Special left operands trigger the failure paths, ordinary operands are
  # calculated by operator.
  @sleep 909_090
  @invalid 808_080
  @busy 707_070
  @unavailable 606_060

  def calculate(%Calculator.V1.CalculateRequest{} = request, stream) do
    relay_correlation_id(stream)

    left = String.to_integer(request.left)
    right = String.to_integer(request.right)

    cond do
      left == @sleep ->
        Process.sleep(4_800)
        %Calculator.V1.CalculateResponse{result: "0"}

      left == @invalid ->
        raise GRPC.RPCError, status: :invalid_argument, message: "left operand must be an integer"

      left == @busy ->
        raise GRPC.RPCError, status: :resource_exhausted, message: "operand too large"

      left == @unavailable ->
        raise GRPC.RPCError, status: :unavailable, message: "service down"

      true ->
        %Calculator.V1.CalculateResponse{
          result: calculate(request.operator, left, right) |> Integer.to_string()
        }
    end
  end

  defp calculate("+", left, right), do: left + right
  defp calculate("-", left, right), do: left - right
  defp calculate("*", left, right), do: left * right
  defp calculate("/", left, right), do: div(left, right)

  defp relay_correlation_id(%{http_request_headers: headers}) when is_map(headers) do
    case Map.get(headers, "x-correlation-id") do
      nil -> :ok
      id -> send(:grpc_test_collector, {:correlation_id, id})
    end
  end

  defp relay_correlation_id(_stream), do: :ok
end

defmodule Backend.GrpcClientTest.Endpoint do
  @moduledoc false

  use GRPC.Endpoint

  run(Backend.GrpcClientTest.Server)
end

defmodule Backend.GrpcClientTest do
  use ExUnit.Case, async: false

  alias Backend.Calculator

  @sleep_operand 909_090
  @invalid_operand 808_080
  @busy_operand 707_070
  @unavailable_operand 606_060

  @env_names [
    "CALC_ADD_HOST",
    "CALC_ADD_GRPC_PORT",
    "CALC_SUB_HOST",
    "CALC_SUB_GRPC_PORT",
    "CALC_MUL_HOST",
    "CALC_MUL_GRPC_PORT",
    "CALC_DIV_HOST",
    "CALC_DIV_GRPC_PORT"
  ]

  setup_all do
    start_supervised!(
      {GRPC.Server.Supervisor,
       endpoint: Backend.GrpcClientTest.Endpoint, port: 0, start_server: true}
    )

    %{port: :ranch.get_port(inspect(Backend.GrpcClientTest.Endpoint))}
  end

  setup do
    Process.register(self(), :grpc_test_collector)

    saved_env = for name <- @env_names, do: {name, System.get_env(name)}
    for {name, _value} <- saved_env, do: System.delete_env(name)

    saved_config = Application.get_env(:backend, :calc_grpc)
    Application.delete_env(:backend, :calc_grpc)

    on_exit(fn ->
      for {name, value} <- saved_env do
        if value, do: System.put_env(name, value), else: System.delete_env(name)
      end

      if saved_config do
        Application.put_env(:backend, :calc_grpc, saved_config)
      else
        Application.delete_env(:backend, :calc_grpc)
      end
    end)

    :ok
  end

  defp configure(host_var, port_var, host, port) do
    config =
      :backend
      |> Application.get_env(:calc_grpc, %{})
      |> Map.put(host_var, host)
      |> Map.put(port_var, port)

    Application.put_env(:backend, :calc_grpc, config)
  end

  defp configure_add(host, port), do: configure("CALC_ADD_HOST", "CALC_ADD_GRPC_PORT", host, port)

  describe "gRPC dispatch" do
    test "all four operations succeed against the in-process server", %{port: port} do
      configure_add("127.0.0.1", port)
      configure("CALC_SUB_HOST", "CALC_SUB_GRPC_PORT", "127.0.0.1", port)
      configure("CALC_MUL_HOST", "CALC_MUL_GRPC_PORT", "127.0.0.1", port)
      configure("CALC_DIV_HOST", "CALC_DIV_GRPC_PORT", "127.0.0.1", port)

      assert Calculator.dispatch("+", 2, 3) == {:ok, 5}
      assert Calculator.dispatch("-", 2, 3) == {:ok, -1}
      assert Calculator.dispatch("*", 2, 3) == {:ok, 6}
      assert Calculator.dispatch("/", 6, 2) == {:ok, 3}
    end

    test "maps UNAVAILABLE to the unreachable message", %{port: port} do
      configure_add("127.0.0.1", port)

      assert Calculator.dispatch("+", @unavailable_operand, 1) ==
               {:error, "calc service add unreachable"}
    end

    test "maps DEADLINE_EXCEEDED to the timeout message", %{port: port} do
      configure_add("127.0.0.1", port)

      assert Calculator.dispatch("+", @sleep_operand, 1) ==
               {:error, "calc service add timed out after 4500 ms"}
    end

    test "maps INVALID_ARGUMENT to the server message", %{port: port} do
      configure_add("127.0.0.1", port)

      assert Calculator.dispatch("+", @invalid_operand, 1) ==
               {:error, "left operand must be an integer"}
    end

    test "maps RESOURCE_EXHAUSTED to the busy message", %{port: port} do
      configure_add("127.0.0.1", port)

      assert Calculator.dispatch("+", @busy_operand, 1) ==
               {:error, "calc service add is busy, try again later"}
    end

    test "sends the correlation id as metadata to the server", %{port: port} do
      configure_add("127.0.0.1", port)
      Logger.metadata(correlation_id: "corr-abc-123")

      assert Calculator.dispatch("+", 2, 3) == {:ok, 5}
      assert_receive {:correlation_id, "corr-abc-123"}
    end

    test "falls back to the local implementation without an environment" do
      assert Calculator.dispatch("+", 2, 3) == {:ok, 5}
      assert Calculator.dispatch("*", 2, 3) == {:ok, 6}
    end
  end
end
