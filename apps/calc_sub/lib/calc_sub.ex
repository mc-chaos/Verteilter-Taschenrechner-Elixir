defmodule CalcSub do
  @moduledoc """
  Documentation for `CalcSub`.
  """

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
    left - right
  end
end
