defmodule Backend.ValidationTest do
  use ExUnit.Case, async: true

  alias Backend.Validation

  @operators ["+", "-", "*", "/"]

  defp nines(count), do: String.duplicate("9", count)

  describe "operand length limit" do
    test "accepts an operand with exactly 100 digits" do
      hundred = String.to_integer(nines(100))

      assert {:ok, {^hundred, 1, "+"}} = Validation.validate(hundred, 1, "+")
      assert {:ok, {^hundred, 1, "+"}} = Validation.validate(nines(100), 1, "+")
    end

    test "accepts a signed 100-digit operand" do
      negative = -String.to_integer(nines(100))

      assert {:ok, {^negative, 1, "*"}} =
               Validation.validate("-" <> nines(100), 1, "*")
    end

    test "rejects an operand with 101 digits" do
      assert {:error, "left operand must have at most 100 digits"} =
               Validation.validate(nines(101), 1, "+")

      assert {:error, "right operand must have at most 100 digits"} =
               Validation.validate(1, nines(101), "+")
    end
  end

  describe "zero operands" do
    for operator <- @operators do
      test "rejects a zero left operand for #{operator}" do
        operator = unquote(operator)

        assert {:error, "left operand must not be zero"} =
                 Validation.validate(0, 1, operator)

        assert {:error, "left operand must not be zero"} =
                 Validation.validate("0", 1, operator)
      end
    end

    test "rejects a zero right operand for non-division operators" do
      for operator <- ["+", "-", "*"] do
        assert {:error, "right operand must not be zero"} =
                 Validation.validate(1, 0, operator)
      end
    end

    test "rejects division by zero with the documented message" do
      assert {:error, "division by zero is not allowed"} =
               Validation.validate(10, 0, "/")

      assert {:error, "division by zero is not allowed"} =
               Validation.validate(0, 0, "/")
    end
  end

  describe "operator" do
    test "accepts every supported operator" do
      for operator <- @operators do
        assert {:ok, {2, 3, ^operator}} = Validation.validate(2, 3, operator)
      end
    end

    test "rejects an unknown operator" do
      assert {:error, "operator must be one of +, -, *, /"} =
               Validation.validate(2, 3, "%")

      assert {:error, "operator must be one of +, -, *, /"} =
               Validation.validate(2, 3, nil)
    end

    test "checks the operator before the operands" do
      assert {:error, "operator must be one of +, -, *, /"} =
               Validation.validate("abc", "abc", "?")
    end
  end

  describe "operand parsing" do
    test "accepts integers and trimmed integer strings" do
      assert {:ok, {5, -5, "+"}} = Validation.validate(" 5 ", "-5", "+")
      assert {:ok, {5, 7, "-"}} = Validation.validate(5, 7, "-")
    end

    test "accepts a leading plus sign" do
      assert {:ok, {5, 7, "+"}} = Validation.validate("+5", 7, "+")
    end

    test "rejects non-numeric strings" do
      assert {:error, "left operand must be an integer"} =
               Validation.validate("abc", 1, "+")

      assert {:error, "right operand must be an integer"} =
               Validation.validate(1, "abc", "+")
    end

    test "rejects strings with trailing garbage or no digits" do
      assert {:error, "left operand must be an integer"} =
               Validation.validate("5abc", 1, "+")

      assert {:error, "left operand must be an integer"} =
               Validation.validate("", 1, "+")
    end

    test "rejects values that are neither integers nor strings" do
      assert {:error, "left operand must be an integer"} =
               Validation.validate(nil, 1, "+")

      assert {:error, "right operand must be an integer"} =
               Validation.validate(1, 1.5, "+")
    end
  end
end
