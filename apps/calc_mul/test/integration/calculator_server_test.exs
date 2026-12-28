defmodule CalcMul.Grpc.CalculatorServerTest do
  use ExUnit.Case, async: true

  alias CalcMul.Grpc.CalculatorServer
  alias Calculator.V1.Calculator.Stub
  alias Calculator.V1.{CalculateRequest, CalculateResponse}

  @id "req-mul-1"
  @connect_timeout_ms 5_000
  @connect_retry_interval_ms 50

  defp request(attrs) do
    struct(%CalculateRequest{id: @id, left: "6", right: "7", operator: "*"}, attrs)
  end

  defp connect(port) do
    connect_until(port, System.monotonic_time(:millisecond) + @connect_timeout_ms)
  end

  defp connect_until(port, deadline) do
    case GRPC.Stub.connect("localhost:#{port}", adapter: GRPC.Client.Adapters.Mint) do
      {:ok, channel} ->
        channel

      {:error, reason} ->
        if System.monotonic_time(:millisecond) < deadline do
          Process.sleep(@connect_retry_interval_ms)
          connect_until(port, deadline)
        else
          flunk(
            "could not connect to the gRPC listener on localhost:#{port} " <>
              "within #{@connect_timeout_ms} ms: #{inspect(reason)}"
          )
        end
    end
  end

  describe "calculate/2" do
    test "multiplies the operands and echoes the correlation id" do
      assert CalculatorServer.calculate(request([]), nil) == %CalculateResponse{
               id: @id,
               status: "completed",
               result: "42",
               error: ""
             }
    end

    test "handles negative operands and 100-digit operands" do
      assert CalculatorServer.calculate(request(left: "-6", right: "7"), nil) ==
               %CalculateResponse{id: @id, status: "completed", result: "-42", error: ""}

      left = String.duplicate("9", 100)
      expected = "1" <> String.duplicate("9", 99) <> "8"

      assert CalculatorServer.calculate(request(left: left, right: "2"), nil) ==
               %CalculateResponse{
                 id: @id,
                 status: "completed",
                 result: expected,
                 error: ""
               }
    end

    test "rejects zero operands naming the offending field" do
      assert CalculatorServer.calculate(request(left: "0"), nil) ==
               %CalculateResponse{
                 id: @id,
                 status: "failed",
                 result: "",
                 error: "left must not be zero"
               }

      assert CalculatorServer.calculate(request(right: "0"), nil) ==
               %CalculateResponse{
                 id: @id,
                 status: "failed",
                 result: "",
                 error: "right must not be zero"
               }
    end

    test "rejects non-integer operands naming the offending field" do
      assert CalculatorServer.calculate(request(left: "abc"), nil) ==
               %CalculateResponse{
                 id: @id,
                 status: "failed",
                 result: "",
                 error: "left must be an integer"
               }

      assert CalculatorServer.calculate(request(right: "1.5"), nil) ==
               %CalculateResponse{
                 id: @id,
                 status: "failed",
                 result: "",
                 error: "right must be an integer"
               }

      assert CalculatorServer.calculate(request(right: nil), nil) ==
               %CalculateResponse{
                 id: @id,
                 status: "failed",
                 result: "",
                 error: "right must be an integer string"
               }
    end

    test "rejects operands longer than 100 digits naming the offending field" do
      too_long = String.duplicate("9", 101)

      assert CalculatorServer.calculate(request(left: too_long), nil) ==
               %CalculateResponse{
                 id: @id,
                 status: "failed",
                 result: "",
                 error: "left must have at most 100 digits"
               }

      assert CalculatorServer.calculate(request(right: too_long), nil) ==
               %CalculateResponse{
                 id: @id,
                 status: "failed",
                 result: "",
                 error: "right must have at most 100 digits"
               }
    end
  end

  describe "gRPC round-trip" do
    test "answers Calculate over the configured port" do
      port = CalcMul.Application.port()
      channel = connect(port)

      try do
        request = %CalculateRequest{id: "grpc-mul-1", left: "-6", right: "7", operator: "*"}

        assert {:ok, response} = Stub.calculate(channel, request)

        assert response == %CalculateResponse{
                 id: "grpc-mul-1",
                 status: "completed",
                 result: "-42",
                 error: ""
               }
      after
        GRPC.Stub.disconnect(channel)
      end
    end
  end
end
