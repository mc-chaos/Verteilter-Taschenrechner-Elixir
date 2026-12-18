defmodule CalcMul do
  @moduledoc """
  Documentation for `CalcMul`.
  """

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
    left * right
  end
end
