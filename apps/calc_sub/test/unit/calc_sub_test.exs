defmodule CalcSubTest do
  use ExUnit.Case, async: true

  doctest CalcSub

  @hundred_nines String.duplicate("9", 100)

  test "subtracts arbitrary-precision integers exactly" do
    big = String.to_integer(@hundred_nines)

    assert CalcSub.subtract(big, 1) ==
             String.to_integer(String.duplicate("9", 99) <> "8")

    assert CalcSub.subtract(big, big) == 0
  end

  test "handles negative operands" do
    assert CalcSub.subtract(-4, 2) == -6
    assert CalcSub.subtract(4, -2) == 6
    assert CalcSub.subtract(-4, -2) == -2
  end

  test "returns a valid zero for equal operands" do
    assert CalcSub.subtract(3, 3) == 0
  end
end
