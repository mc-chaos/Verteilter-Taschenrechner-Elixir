defmodule CalcDiv do
  @moduledoc """
  Division service.

  Every call starts an OpenTelemetry span and logs the operands and the
  result. When the caller set the correlation ID in the Logger metadata
  (the backend does), the log line carries it too.
  """

  require Logger

  @doc """
  Hello world.

  ## Examples

      iex> CalcDiv.hello()
      :world

  """
  def hello do
    :world
  end

  @doc """
  Truncating integer division: the result is rounded toward zero.

  A zero divisor is rejected before dispatch by `Backend.Validation`; the
  guard keeps the arithmetic itself honest.

  ## Examples

      iex> CalcDiv.divide(7, 2)
      3

      iex> CalcDiv.divide(-7, 2)
      -3

  """
  def divide(left, right) when is_integer(left) and is_integer(right) and right != 0 do
    attributes = %{
      "calc.operator" => "/",
      "calc.left" => Integer.to_string(left),
      "calc.right" => Integer.to_string(right)
    }

    :otel_tracer.with_span(
      :opentelemetry.get_tracer(),
      "calc_div.divide",
      %{attributes: attributes},
      fn _span_ctx ->
        result = div(left, right)
        Logger.info("calc_div: #{left} / #{right} = #{result}")
        result
      end
    )
  end
end
