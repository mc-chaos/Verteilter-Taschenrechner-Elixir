defmodule CalcMul do
  @moduledoc "Multiplication service for two arbitrary-precision integers."

  @doc """
  Multiplies two integers and returns the exact product.

  ## Examples

      iex> CalcMul.multiply(6, 7)
      42

      iex> CalcMul.multiply(-6, 7)
      -42

  """
  @spec multiply(integer(), integer()) :: integer()
  def multiply(left, right) when is_integer(left) and is_integer(right), do: left * right
end
