defmodule CalcAdd do
  @moduledoc "Addition service for two arbitrary-precision integers."

  @doc """
  Adds two integers and returns the exact sum.

  ## Examples

      iex> CalcAdd.add(2, 3)
      5

      iex> CalcAdd.add(999_999_999_999_999_999_999, 1)
      1000000000000000000000

  """
  @spec add(integer(), integer()) :: integer()
  def add(left, right) when is_integer(left) and is_integer(right), do: left + right
end
