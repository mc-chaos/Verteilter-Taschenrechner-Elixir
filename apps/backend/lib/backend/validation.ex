defmodule Backend.Validation do
  @moduledoc """
  Input validation for the calculation path (the documented 400 path).

  An operand must be an integer with at most 100 digits and must not be zero;
  the operator must be one of `+`, `-`, `*`, `/`; a division by zero is
  rejected. Every rejection returns `{:error, message}` with a human-readable
  message that names the offending field.

  The caller (`Backend.Server`) answers with that message and creates no job,
  no database row and no stream entry.
  """

  @max_digits 100
  @operators ["+", "-", "*", "/"]

  @type operator :: String.t()

  @doc """
  Validates the raw form values.

  Operands may be integers or strings (the LiveView form sends strings).
  Returns the parsed values and the operator on success.
  """
  @spec validate(term(), term(), term()) ::
          {:ok, {integer(), integer(), operator()}} | {:error, String.t()}
  def validate(left, right, operator) do
    with {:ok, operator} <- validate_operator(operator),
         {:ok, left} <- parse_operand("left", left),
         {:ok, right} <- parse_operand("right", right),
         :ok <- validate_zero(operator, left, right) do
      {:ok, {left, right, operator}}
    end
  end

  defp validate_operator(operator) when operator in @operators, do: {:ok, operator}

  defp validate_operator(_operator),
    do: {:error, "operator must be one of +, -, *, /"}

  defp parse_operand(field, value) when is_integer(value), do: check_operand(field, value)

  defp parse_operand(field, value) when is_binary(value) do
    case Integer.parse(String.trim(value)) do
      {integer, ""} -> check_operand(field, integer)
      _other -> {:error, "#{field} operand must be an integer"}
    end
  end

  defp parse_operand(field, _value), do: {:error, "#{field} operand must be an integer"}

  defp check_operand(field, integer) do
    if digit_count(integer) > @max_digits do
      {:error, "#{field} operand must have at most #{@max_digits} digits"}
    else
      {:ok, integer}
    end
  end

  defp digit_count(integer), do: integer |> abs() |> Integer.digits() |> length()

  defp validate_zero("/", _left, 0), do: {:error, "division by zero is not allowed"}
  defp validate_zero(_operator, 0, _right), do: {:error, "left operand must not be zero"}
  defp validate_zero(_operator, _left, 0), do: {:error, "right operand must not be zero"}
  defp validate_zero(_operator, _left, _right), do: :ok
end
