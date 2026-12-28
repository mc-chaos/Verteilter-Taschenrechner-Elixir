defmodule CalcProto.Validation do
  @moduledoc """
  Shared validation and parsing for decimal integer operands.

  An operand is an integer string with an optional sign and at most 100
  digits. Zero is rejected as an operand, including as a divisor. Errors
  name the offending field (`left` or `right`).
  """

  @max_digits 100

  @doc """
  Parses one operand field into an integer.

  Returns `{:ok, integer}` or `{:error, message}` with a message naming
  `field`.
  """
  @spec parse_operand(atom() | String.t(), term()) :: {:ok, integer()} | {:error, String.t()}
  def parse_operand(field, value) do
    name = to_string(field)

    cond do
      not is_binary(value) ->
        {:error, "#{name} must be an integer string"}

      not Regex.match?(~r/\A[+-]?[0-9]+\z/, value) ->
        {:error, "#{name} must be an integer"}

      digit_count(value) > @max_digits ->
        {:error, "#{name} must have at most #{@max_digits} digits"}

      String.to_integer(value) == 0 ->
        {:error, "#{name} must not be zero"}

      true ->
        {:ok, String.to_integer(value)}
    end
  end

  @doc """
  Parses and validates both operands, left first.
  """
  @spec parse_operands(term(), term()) ::
          {:ok, {integer(), integer()}} | {:error, String.t()}
  def parse_operands(left, right) do
    with {:ok, left} <- parse_operand(:left, left),
         {:ok, right} <- parse_operand(:right, right) do
      {:ok, {left, right}}
    end
  end

  defp digit_count(value) do
    value
    |> String.replace_prefix("+", "")
    |> String.replace_prefix("-", "")
    |> byte_size()
  end
end
