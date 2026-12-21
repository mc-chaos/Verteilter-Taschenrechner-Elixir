defmodule CalculatorRoundTripTest do
  use ExUnit.Case, async: true

  alias Calculator.V1.CalculateRequest
  alias Calculator.V1.CalculateResponse

  @max_digits String.duplicate("9", 100)

  defmodule CapturingAdapter do
    @moduledoc false

    def send_request(_stream, message, opts) do
      send(self(), {:sent, message, opts})

      %{
        __interface__: %{
          receive_data: fn _stream, _opts -> {:ok, %Calculator.V1.CalculateResponse{result: "0"}} end
        }
      }
    end
  end

  test "a CalculateRequest survives encode and decode unchanged" do
    request = %CalculateRequest{
      left: "123456789012345678901234567890",
      right: "-98765432109876543210",
      operator: "+"
    }

    assert request |> CalculateRequest.encode() |> CalculateRequest.decode() == request
  end

  test "a CalculateResponse survives encode and decode unchanged" do
    response = %CalculateResponse{result: "-12345678901234567890"}

    assert response |> CalculateResponse.encode() |> CalculateResponse.decode() == response
  end

  test "empty and 100-digit operands survive the round trip" do
    assert byte_size(@max_digits) == 100

    for left <- ["", @max_digits], right <- ["", @max_digits] do
      request = %CalculateRequest{left: left, right: right, operator: "*"}

      assert request |> CalculateRequest.encode() |> CalculateRequest.decode() == request
    end
  end

  test "the generated stub hands metadata with a correlation id to the call" do
    channel = %GRPC.Channel{
      adapter: CapturingAdapter,
      adapter_payload: %{},
      codec: GRPC.Codec.Proto
    }

    metadata = %{"x-correlation-id" => "test-correlation-123"}
    request = %CalculateRequest{left: "1", right: "2", operator: "+"}

    assert {:ok, %CalculateResponse{result: "0"}} =
             Calculator.V1.Calculator.Stub.calculate(channel, request, metadata: metadata)

    assert_received {:sent, _message, opts}
    assert opts[:metadata] == metadata
  end
end
