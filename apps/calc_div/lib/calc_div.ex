defmodule CalcDiv do
  @moduledoc "Truncating integer division service for two arbitrary-precision integers."

  @doc """
  Divides `left` by `right`, truncating toward zero.

  A zero divisor is rejected before this function is called; calling it with
  `right == 0` raises `ArithmeticError` from `Kernel.div/2`.

  ## Examples

      iex> CalcDiv.divide(7, 2)
      3

      iex> CalcDiv.divide(-7, 2)
      -3

  """
  @spec divide(integer(), integer()) :: integer()
  def divide(left, right) when is_integer(left) and is_integer(right), do: div(left, right)
end
