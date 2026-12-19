defmodule CalcAdd do
  @moduledoc """
  Addition service.

  Every call starts an OpenTelemetry span and logs the operands and the
  result. When the caller set the correlation ID in the Logger metadata
  (the backend does), the log line carries it too.
  """

  require Logger

  @doc """
  Hello world.

  ## Examples

      iex> CalcAdd.hello()
      :world

  """
  def hello do
    :world
  end

  @doc """
  Adds two integers and returns the exact sum (arbitrary precision).

  ## Examples

      iex> CalcAdd.add(2, 3)
      5

  """
  def add(left, right) when is_integer(left) and is_integer(right) do
    attributes = %{
      "calc.operator" => "+",
      "calc.left" => Integer.to_string(left),
      "calc.right" => Integer.to_string(right)
    }

    :otel_tracer.with_span(
      :opentelemetry.get_tracer(),
      "calc_add.add",
      %{attributes: attributes},
      fn _span_ctx ->
        result = left + right
        Logger.info("calc_add: #{left} + #{right} = #{result}")
        result
      end
    )
  end
end
