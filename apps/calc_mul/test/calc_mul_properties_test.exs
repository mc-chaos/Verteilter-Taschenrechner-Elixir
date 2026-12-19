defmodule CalcMulPropertiesTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  doctest CalcMul

  @hundred_digit_min Integer.pow(10, 99)
  @hundred_digit_max Integer.pow(10, 100) - 1

  defp hundred_digit_integer do
    StreamData.integer(@hundred_digit_min..@hundred_digit_max)
  end

  property "multiplication is commutative" do
    check all left <- integer(), right <- integer() do
      assert CalcMul.multiply(left, right) == CalcMul.multiply(right, left)
    end
  end

  property "one is the multiplicative identity" do
    check all value <- integer() do
      assert CalcMul.multiply(value, 1) == value
    end
  end

  property "zero annihilates" do
    check all value <- integer() do
      assert CalcMul.multiply(value, 0) == 0
    end
  end

  property "multiplication is associative" do
    check all a <- integer(), b <- integer(), c <- integer() do
      assert CalcMul.multiply(CalcMul.multiply(a, b), c) ==
               CalcMul.multiply(a, CalcMul.multiply(b, c))
    end
  end

  property "multiplication distributes over addition" do
    check all a <- integer(), b <- integer(), c <- integer() do
      assert CalcMul.multiply(a, b + c) ==
               CalcMul.multiply(a, b) + CalcMul.multiply(a, c)
    end
  end

  property "100-digit operands (the operand boundary) are multiplied exactly" do
    check all a <- hundred_digit_integer(), b <- hundred_digit_integer() do
      assert CalcMul.multiply(a, b) == a * b
    end
  end
end
