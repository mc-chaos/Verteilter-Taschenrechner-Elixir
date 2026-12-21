defmodule CalcMul.Grpc.CalculatorServer do
  @moduledoc """
  gRPC server for the calculator contract.

  Operands arrive as decimal strings; they are validated and converted before
  `CalcMul.multiply/2` runs. Bad input maps to `INVALID_ARGUMENT`, an exceeded
  operand limit to `RESOURCE_EXHAUSTED` (ADR-0006). The request's operator must
  be `"*"`. The correlation ID from the `x-correlation-id` metadata becomes
  Logger metadata.
  """

  use GRPC.Server, service: Calculator.V1.Calculator.Service

  require Logger

  @max_digits 100
  @operator "*"

  def calculate(%Calculator.V1.CalculateRequest{} = request, stream) do
    correlation_id = correlation_id(stream)

    if correlation_id do
      Logger.metadata(correlation_id: correlation_id)
    end

    Logger.info("calc_mul gRPC: Calculate")

    with :ok <- check_operator(request.operator),
         {:ok, left} <- parse_operand("left", request.left),
         {:ok, right} <- parse_operand("right", request.right) do
      %Calculator.V1.CalculateResponse{
        result: left |> CalcMul.multiply(right) |> Integer.to_string()
      }
    else
      {:error, status, message} ->
        raise GRPC.RPCError, status: status, message: message
    end
  end

  defp correlation_id(%{http_request_headers: headers}) when is_map(headers) do
    Map.get(headers, "x-correlation-id")
  end

  defp correlation_id(_stream), do: nil

  defp check_operator(@operator), do: :ok

  defp check_operator(_operator),
    do: {:error, :invalid_argument, "operator must be \"#{@operator}\""}

  defp parse_operand(field, value) when is_binary(value) do
    case Integer.parse(String.trim(value)) do
      {integer, ""} -> check_operand(field, integer)
      _other -> {:error, :invalid_argument, "#{field} operand must be an integer"}
    end
  end

  defp parse_operand(field, _value),
    do: {:error, :invalid_argument, "#{field} operand must be an integer"}

  defp check_operand(field, integer) do
    if digit_count(integer) > @max_digits do
      {:error, :resource_exhausted, "#{field} operand must have at most #{@max_digits} digits"}
    else
      {:ok, integer}
    end
  end

  defp digit_count(integer), do: integer |> abs() |> Integer.digits() |> length()
end
