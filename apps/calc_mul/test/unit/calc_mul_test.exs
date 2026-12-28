defmodule CalcMulTest do
  use ExUnit.Case, async: true

  doctest CalcMul

  test "multiplies arbitrary-precision integers exactly" do
    assert CalcMul.multiply(999_999_999_999_999_999_999, 2) ==
             1_999_999_999_999_999_999_998

    big = String.to_integer(String.duplicate("9", 50))

    expected =
      String.to_integer(String.duplicate("9", 49) <> "8" <> String.duplicate("0", 49) <> "1")

    assert CalcMul.multiply(big, big) == expected
  end

  test "handles negative operands" do
    assert CalcMul.multiply(-6, 7) == -42
    assert CalcMul.multiply(6, -7) == -42
    assert CalcMul.multiply(-6, -7) == 42
  end
end
