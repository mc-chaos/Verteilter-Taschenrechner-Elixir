defmodule Backend.Calculator do
  @moduledoc """
  Dispatches a validated job to the `calc_*` application for its operator.

  In M1 the calc applications are part of the same umbrella and are called
  directly. A later milestone can move this dispatch behind Erlang
  distribution without changing the caller.
  """

  @doc """
  Calculates `left <operator> right` for a validated operator.
  """
  @spec dispatch(String.t(), integer(), integer()) ::
          {:ok, integer()} | {:error, String.t()}
  def dispatch("+", left, right), do: {:ok, CalcAdd.add(left, right)}
  def dispatch("-", left, right), do: {:ok, CalcSub.subtract(left, right)}
  def dispatch("*", left, right), do: {:ok, CalcMul.multiply(left, right)}
  def dispatch("/", left, right), do: {:ok, CalcDiv.divide(left, right)}

  def dispatch(operator, _left, _right),
    do: {:error, "unsupported operator: #{operator}"}
end
