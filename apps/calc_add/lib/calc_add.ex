defmodule CalcAdd do
  @moduledoc """
  Documentation for `CalcAdd`.
  """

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
    left + right
  end
end
