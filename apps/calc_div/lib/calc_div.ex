defmodule CalcDiv do
  @moduledoc """
  Documentation for `CalcDiv`.
  """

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
    div(left, right)
  end
end
