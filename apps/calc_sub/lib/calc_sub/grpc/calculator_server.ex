defmodule CalcSub.Grpc.CalculatorServer do
  @moduledoc "gRPC server for `calculator.v1.Calculator` handling subtraction."

  use GRPC.Server, service: Calculator.V1.Calculator.Service

  alias Calculator.V1.{CalculateRequest, CalculateResponse}
  alias CalcProto.Validation

  @doc "Handles a `Calculate` request by subtracting the operands."
  @spec calculate(CalculateRequest.t(), GRPC.Server.Stream.t() | nil) :: CalculateResponse.t()
  def calculate(%CalculateRequest{} = request, _stream) do
    case Validation.parse_operands(request.left, request.right) do
      {:ok, {left, right}} ->
        %CalculateResponse{
          id: request.id,
          status: "completed",
          result: left |> CalcSub.subtract(right) |> Integer.to_string()
        }

      {:error, message} ->
        %CalculateResponse{id: request.id, status: "failed", error: message}
    end
  end
end
