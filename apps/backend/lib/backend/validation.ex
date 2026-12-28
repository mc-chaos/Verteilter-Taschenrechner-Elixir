defmodule Backend.Validation do
  @moduledoc """
  Validates the operands and the operator of a calculation request.

  An operand is an integer with an optional sign, at most 100 digits and not
  zero. The operator must be one of `+`, `-`, `*`, `/`. Validation errors
  name the offending field.
  """

  alias CalcProto.Validation

  @operators ~w(+ - * /)

  @doc """
  Validates both operands and the operator.

  Returns `{:ok, {left, right}}` with the parsed integers or
  `{:error, message}` naming the offending field.
  """
  @spec validate(term(), term(), term()) ::
          {:ok, {integer(), integer()}} | {:error, String.t()}
  def validate(left, right, operator) do
    with :ok <- validate_operator(operator),
         {:ok, {left, right}} <- Validation.parse_operands(left, right) do
      {:ok, {left, right}}
    end
  end

  @doc "Returns the supported operators."
  @spec operators() :: [String.t()]
  def operators, do: @operators

  defp validate_operator(operator) when operator in @operators, do: :ok

  defp validate_operator(_operator) do
    {:error, "operator must be one of +, -, *, /"}
  end
end
