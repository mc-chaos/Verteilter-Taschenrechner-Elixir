defmodule Frontend.BackendClientTest.Server do
  @moduledoc false

  use GRPC.Server, service: Calculator.V1.Backend.Service

  alias Calculator.V1.{
    Calculation,
    HistoryResponse,
    JobResponse,
    ResultResponse,
    ValidateResponse
  }

  @collector :backend_client_test_collector

  # Special operands trigger the failure paths; ordinary operands succeed.
  def calculate(%Calculator.V1.JobRequest{left: left, right: right, operator: operator}, stream) do
    relay_correlation_id(stream)

    case left do
      "unavailable" ->
        raise GRPC.RPCError, status: :unavailable, message: "service down"

      "invalid" ->
        raise GRPC.RPCError, status: :invalid_argument, message: "left operand must be an integer"

      "slow" ->
        Process.sleep(300)
        %JobResponse{id: "slow-id", result: "0"}

      _other ->
        %JobResponse{id: "job-1", result: calculate(operator, left, right)}
    end
  end

  def validate(%Calculator.V1.ValidateRequest{left: left}, _stream) do
    if left == "invalid" do
      raise GRPC.RPCError, status: :invalid_argument, message: "left operand must be an integer"
    end

    %ValidateResponse{left: left, right: "3", operator: "+"}
  end

  def get_result(%Calculator.V1.ResultRequest{id: "missing"}, _stream) do
    raise GRPC.RPCError, status: :not_found, message: "calculation not found"
  end

  def get_result(%Calculator.V1.ResultRequest{id: "unavailable"}, _stream) do
    raise GRPC.RPCError, status: :unavailable, message: "service down"
  end

  def get_result(%Calculator.V1.ResultRequest{id: id}, _stream) do
    %ResultResponse{
      calculation: %Calculation{
        id: id,
        left: "2",
        right: "3",
        operator: "+",
        status: "completed",
        result: "5"
      }
    }
  end

  def history(%Calculator.V1.HistoryRequest{}, _stream) do
    %HistoryResponse{
      calculations: [
        %Calculation{id: "old-1", status: "completed", result: "5", error: ""}
      ]
    }
  end

  defp calculate("+", left, right), do: Integer.to_string(int(left) + int(right))
  defp calculate("*", left, right), do: Integer.to_string(int(left) * int(right))
  defp calculate(_operator, _left, _right), do: "0"

  defp int(value), do: String.to_integer(value)

  defp relay_correlation_id(%{http_request_headers: headers}) when is_map(headers) do
    case Map.get(headers, "x-correlation-id") do
      nil -> :ok
      id -> send(@collector, {:correlation_id, id})
    end
  end

  defp relay_correlation_id(_stream), do: :ok
end

defmodule Frontend.BackendClientTest.Endpoint do
  @moduledoc false

  use GRPC.Endpoint

  run(Frontend.BackendClientTest.Server)
end

defmodule Frontend.BackendClientTest do
  @moduledoc """
  Behaviour of `Frontend.BackendClient` against a real gRPC stub and server.

  The in-process server answers by request content, so the tests observe the
  client's status mapping, its metadata and its error normalization at the
  interface.
  """

  use ExUnit.Case, async: false

  require Logger

  alias Frontend.BackendClient

  @endpoint Frontend.BackendClientTest.Endpoint

  setup_all do
    start_supervised!({GRPC.Server.Supervisor, endpoint: @endpoint, port: 0, start_server: true})

    %{port: :ranch.get_port(inspect(@endpoint))}
  end

  setup do
    Process.register(self(), :backend_client_test_collector)
    :ok
  end

  describe "calculate/5" do
    test "returns the id and the result of a successful call", %{port: port} do
      assert {:ok, %{id: "job-1", result: "5"}} =
               BackendClient.calculate("2", "3", "+", nil, options(port))
    end

    test "maps UNAVAILABLE to the unreachable message", %{port: port} do
      assert BackendClient.calculate("unavailable", "1", "+", nil, options(port)) ==
               {:error, "backend unreachable: service down"}
    end

    test "maps DEADLINE_EXCEEDED to the timeout message", %{port: port} do
      assert BackendClient.calculate("slow", "1", "+", nil, options(port, timeout: 50)) ==
               {:error, "backend timed out after 4500 ms"}
    end

    test "maps INVALID_ARGUMENT to the server message", %{port: port} do
      assert BackendClient.calculate("invalid", "1", "+", nil, options(port)) ==
               {:error, "left operand must be an integer"}
    end

    test "sends the correlation id as metadata", %{port: port} do
      Logger.metadata(correlation_id: "corr-abc-123")

      assert {:ok, %{id: "job-1"}} =
               BackendClient.calculate("2", "3", "+", nil, options(port))

      assert_receive {:correlation_id, "corr-abc-123"}
    end
  end

  describe "validate/4" do
    test "returns :ok for valid input and the message for invalid input", %{port: port} do
      assert BackendClient.validate("2", "3", "+", options(port)) == :ok

      assert BackendClient.validate("invalid", "3", "+", options(port)) ==
               {:error, "left operand must be an integer"}
    end
  end

  describe "result/3" do
    test "maps a row to the documented map", %{port: port} do
      assert {:ok, entry} = BackendClient.result("known-id", nil, options(port))
      assert entry["id"] == "known-id"
      assert entry["status"] == "completed"
      assert entry["result"] == "5"
      assert entry["error"] == nil
      refute Map.has_key?(entry, "user_id")
    end

    test "maps NOT_FOUND to :not_found", %{port: port} do
      assert BackendClient.result("missing", nil, options(port)) == {:error, :not_found}
    end

    test "normalizes UNAVAILABLE to the unreachable message", %{port: port} do
      assert BackendClient.result("unavailable", nil, options(port)) ==
               {:error, "backend unreachable: service down"}
    end
  end

  describe "history/3" do
    test "returns the mapped entries", %{port: port} do
      assert {:ok, [entry]} = BackendClient.history(nil, nil, options(port))
      assert entry["id"] == "old-1"
      assert entry["result"] == "5"
      assert entry["error"] == nil
    end
  end

  defp options(port, overrides \\ []) do
    Keyword.merge([host: "127.0.0.1", port: port, timeout: 2_000], overrides)
  end
end
