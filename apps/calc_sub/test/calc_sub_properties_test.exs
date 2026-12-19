defmodule CalcSubPropertiesTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  doctest CalcSub

  @hundred_digit_min Integer.pow(10, 99)
  @hundred_digit_max Integer.pow(10, 100) - 1

  defp hundred_digit_integer do
    StreamData.integer(@hundred_digit_min..@hundred_digit_max)
  end

  property "zero is the subtractive identity" do
    check all value <- integer() do
      assert CalcSub.subtract(value, 0) == value
    end
  end

  property "subtracting a value from itself is zero" do
    check all value <- integer() do
      assert CalcSub.subtract(value, value) == 0
    end
  end

  property "subtraction is antisymmetric" do
    check all a <- integer(), b <- integer() do
      assert CalcSub.subtract(a, b) == -CalcSub.subtract(b, a)
    end
  end

  property "subtraction undoes addition" do
    check all a <- integer(), b <- integer() do
      assert CalcSub.subtract(a + b, b) == a
    end
  end

  property "100-digit operands (the operand boundary) are subtracted exactly" do
    check all a <- hundred_digit_integer(), b <- hundred_digit_integer() do
      assert CalcSub.subtract(a, b) == a - b
    end
  end
end
