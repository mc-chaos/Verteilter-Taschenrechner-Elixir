defmodule CalcAddPropertiesTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  doctest CalcAdd

  @hundred_digit_min Integer.pow(10, 99)
  @hundred_digit_max Integer.pow(10, 100) - 1

  defp hundred_digit_integer do
    StreamData.integer(@hundred_digit_min..@hundred_digit_max)
  end

  property "addition is commutative" do
    check all left <- integer(), right <- integer() do
      assert CalcAdd.add(left, right) == CalcAdd.add(right, left)
    end
  end

  property "zero is the additive identity" do
    check all value <- integer() do
      assert CalcAdd.add(value, 0) == value
    end
  end

  property "a value plus its negation is zero" do
    check all value <- integer() do
      assert CalcAdd.add(value, -value) == 0
    end
  end

  property "addition is associative" do
    check all a <- integer(), b <- integer(), c <- integer() do
      assert CalcAdd.add(CalcAdd.add(a, b), c) == CalcAdd.add(a, CalcAdd.add(b, c))
    end
  end

  property "the inverse via subtraction cancels the operand" do
    check all a <- integer(), b <- integer() do
      assert CalcAdd.add(CalcAdd.add(a, b), -b) == a
    end
  end

  property "100-digit operands (the operand boundary) are added exactly" do
    check all a <- hundred_digit_integer(), b <- hundred_digit_integer() do
      assert CalcAdd.add(a, b) == a + b
    end
  end
end
