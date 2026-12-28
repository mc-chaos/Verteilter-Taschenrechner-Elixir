defmodule CalcSub do
  @moduledoc "Subtraction service for two arbitrary-precision integers."

  @doc """
  Subtracts `right` from `left` and returns the exact difference.

  ## Examples

      iex> CalcSub.subtract(3, 3)
      0

      iex> CalcSub.subtract(-4, 2)
      -6

  """
  @spec subtract(integer(), integer()) :: integer()
  def subtract(left, right) when is_integer(left) and is_integer(right), do: left - right
end
