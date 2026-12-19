defmodule Backend.FrMatrixTest do
  @moduledoc """
  Backend-level matrix entry for FR-007 (operand length limit).

  FR-007 is a range property, so it is checked with StreamData: every operand
  length from 1 to 130 digits is generated, and the acceptance flips exactly
  at the documented boundary of 100 digits. The run uses a fixed ExUnit seed
  so a failure is reproducible:

      MIX_HOME=.tools/mix mix test apps/backend/test/backend/fr_matrix_test.exs --seed 0

  The HTTP-level entries of the FR matrix live in
  `apps/frontend/test/frontend/fr_matrix_acceptance_test.exs`.
  """

  use ExUnit.Case, async: true
  use ExUnitProperties

  alias Backend.Validation

  @max_digits 100

  # A non-zero operand with exactly `digits` digits.
  defp operand_with_digits(digits), do: "1" <> String.duplicate("0", digits - 1)

  property "FR-007 rejects an operand with more than 100 digits" do
    check all digits <- integer(1..130), max_runs: 60 do
      operand = operand_with_digits(digits)
      assert String.length(operand) == digits

      if digits <= @max_digits do
        assert {:ok, {_left, 1, "+"}} = Validation.validate(operand, 1, "+")
        assert {:ok, {1, _right, "+"}} = Validation.validate(1, operand, "+")
      else
        assert {:error, "left operand must have at most 100 digits"} =
                 Validation.validate(operand, 1, "+")

        assert {:error, "right operand must have at most 100 digits"} =
                 Validation.validate(1, operand, "+")
      end
    end
  end

  test "FR-007 boundary: 100 digits is accepted, 101 is rejected" do
    at_limit = operand_with_digits(@max_digits)
    over_limit = operand_with_digits(@max_digits + 1)

    assert {:ok, _} = Validation.validate(at_limit, 1, "+")
    assert {:error, "left operand must have at most 100 digits"} =
             Validation.validate(over_limit, 1, "+")
  end
end
