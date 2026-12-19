defmodule CalcDivPropertiesTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  doctest CalcDiv

  @hundred_digit_min Integer.pow(10, 99)
  @hundred_digit_max Integer.pow(10, 100) - 1

  defp hundred_digit_integer do
    StreamData.integer(@hundred_digit_min..@hundred_digit_max)
  end

  defp non_zero_integer do
    StreamData.integer() |> StreamData.filter(&(&1 != 0))
  end

  property "division satisfies the Euclidean invariant for a non-zero divisor" do
    check all a <- integer(), b <- non_zero_integer() do
      assert CalcDiv.divide(a, b) * b + rem(a, b) == a
    end
  end

  property "the quotient is truncated toward zero" do
    check all a <- integer(), b <- non_zero_integer() do
      assert CalcDiv.divide(a, b) == trunc(a / b)
      assert abs(CalcDiv.divide(a, b)) == div(abs(a), abs(b))
    end
  end

  property "negating an operand negates the quotient" do
    check all a <- integer(), b <- non_zero_integer() do
      assert CalcDiv.divide(-a, b) == -CalcDiv.divide(a, b)
      assert CalcDiv.divide(a, -b) == -CalcDiv.divide(a, b)
    end
  end

  property "the remainder carries the sign of the dividend or is zero" do
    check all a <- integer(), b <- non_zero_integer() do
      remainder = rem(a, b)
      assert remainder == 0 or sign(remainder) == sign(a)
    end
  end

  property "100-digit operands (the operand boundary) are divided exactly" do
    check all a <- hundred_digit_integer(), b <- non_zero_integer() do
      assert CalcDiv.divide(a, b) * b + rem(a, b) == a
      assert CalcDiv.divide(a, 1) == a
      assert CalcDiv.divide(a, a) == 1
    end
  end

  test "truncation toward zero for explicit sign combinations" do
    assert CalcDiv.divide(-7, 2) == -3
    assert CalcDiv.divide(7, -2) == -3
    assert CalcDiv.divide(-7, -2) == 3
  end

  test "a zero divisor is rejected" do
    assert_raise FunctionClauseError, fn -> CalcDiv.divide(1, 0) end
  end

  defp sign(value) when value > 0, do: 1
  defp sign(value) when value < 0, do: -1
  defp sign(0), do: 0
end
