defmodule CalcDivTest do
  use ExUnit.Case, async: true

  doctest CalcDiv

  test "truncates toward zero" do
    assert CalcDiv.divide(7, 2) == 3
    assert CalcDiv.divide(-7, 2) == -3
    assert CalcDiv.divide(7, -2) == -3
    assert CalcDiv.divide(-7, -2) == 3
    assert CalcDiv.divide(8, 2) == 4
    assert CalcDiv.divide(-8, 2) == -4
  end

  test "returns zero when the quotient truncates to zero" do
    assert CalcDiv.divide(1, 2) == 0
    assert CalcDiv.divide(-1, 2) == 0
  end

  test "divides arbitrary-precision integers exactly" do
    dividend = String.to_integer("1" <> String.duplicate("0", 100))
    divisor = String.to_integer("1" <> String.duplicate("0", 50))

    assert CalcDiv.divide(dividend, divisor) == divisor
  end

  test "raises ArithmeticError for a zero divisor" do
    assert_raise ArithmeticError, fn -> CalcDiv.divide(7, 0) end
    assert_raise ArithmeticError, fn -> CalcDiv.divide(0, 0) end
  end
end
