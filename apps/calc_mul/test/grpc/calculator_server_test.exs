defmodule CalcMul.Grpc.CalculatorServerTest do
  use ExUnit.Case, async: false

  import ExUnit.CaptureLog

  alias Calculator.V1.CalculateRequest
  alias Calculator.V1.Calculator.Stub

  defmodule TestEndpoint do
    @moduledoc false

    use GRPC.Endpoint

    run(CalcMul.Grpc.CalculatorServer)
  end

  setup_all do
    start_supervised!(
      {GRPC.Server.Supervisor, endpoint: TestEndpoint, port: 0, start_server: true}
    )

    port = :ranch.get_port(inspect(TestEndpoint))
    {:ok, channel} =
      GRPC.Stub.connect("localhost:#{port}", adapter: GRPC.Client.Adapters.Mint)

    on_exit(fn -> GRPC.Stub.disconnect(channel) end)

    %{channel: channel}
  end

  defp request(left, right, operator \\ "*") do
    %CalculateRequest{left: left, right: right, operator: operator}
  end

  test "multiplies two operands", %{channel: channel} do
    assert {:ok, %{result: "42"}} = Stub.calculate(channel, request("7", "6"))
  end

  test "rejects a wrong operator with INVALID_ARGUMENT", %{channel: channel} do
    assert {:error, error} = Stub.calculate(channel, request("7", "6", "+"))
    assert error.status == 3
    assert error.message == "operator must be \"*\""
  end

  test "rejects an over-long operand with RESOURCE_EXHAUSTED", %{channel: channel} do
    over_long = String.duplicate("9", 101)

    assert {:error, error} = Stub.calculate(channel, request(over_long, "6"))
    assert error.status == 8
    assert error.message == "left operand must have at most 100 digits"
  end

  test "puts the correlation id into the Logger metadata", %{channel: channel} do
    log =
      capture_log([format: "$metadata$message\n", metadata: :all], fn ->
        assert {:ok, %{result: "42"}} =
                 Stub.calculate(channel, request("7", "6"),
                   metadata: %{"x-correlation-id" => "corr-abc-123"}
                 )

        # Let the logger handler deliver the server process's message.
        Process.sleep(50)
      end)

    assert log =~ "correlation_id=corr-abc-123"
  end
end
