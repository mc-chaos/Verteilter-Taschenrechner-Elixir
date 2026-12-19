defmodule CalcMul do
  @moduledoc """
  Multiplication service.

  Every call starts an OpenTelemetry span and logs the operands and the
  result. When the caller set the correlation ID in the Logger metadata
  (the backend does), the log line carries it too.
  """

  require Logger

  @doc """
  Hello world.

  ## Examples

      iex> CalcMul.hello()
      :world

  """
  def hello do
    :world
  end

  @doc """
  Multiplies two integers and returns the exact product.

  ## Examples

      iex> CalcMul.multiply(2, 3)
      6

  """
  def multiply(left, right) when is_integer(left) and is_integer(right) do
    attributes = %{
      "calc.operator" => "*",
      "calc.left" => Integer.to_string(left),
      "calc.right" => Integer.to_string(right)
    }

    :otel_tracer.with_span(
      :opentelemetry.get_tracer(),
      "calc_mul.multiply",
      %{attributes: attributes},
      fn _span_ctx ->
        result = left * right
        Logger.info("calc_mul: #{left} * #{right} = #{result}")
        result
      end
    )
  end
end
