defmodule CalcSub do
  @moduledoc """
  Subtraction service.

  Every call starts an OpenTelemetry span and logs the operands and the
  result. When the caller set the correlation ID in the Logger metadata
  (the backend does), the log line carries it too.
  """

  require Logger

  @doc """
  Hello world.

  ## Examples

      iex> CalcSub.hello()
      :world

  """
  def hello do
    :world
  end

  @doc """
  Subtracts two integers and returns the exact difference.

  ## Examples

      iex> CalcSub.subtract(2, 3)
      -1

  """
  def subtract(left, right) when is_integer(left) and is_integer(right) do
    attributes = %{
      "calc.operator" => "-",
      "calc.left" => Integer.to_string(left),
      "calc.right" => Integer.to_string(right)
    }

    :otel_tracer.with_span(
      :opentelemetry.get_tracer(),
      "calc_sub.subtract",
      %{attributes: attributes},
      fn _span_ctx ->
        result = left - right
        Logger.info("calc_sub: #{left} - #{right} = #{result}")
        result
      end
    )
  end
end
