defmodule CalcAddTest do
  use ExUnit.Case, async: true

  doctest CalcAdd

  @hundred_nines String.duplicate("9", 100)

  test "adds arbitrary-precision integers exactly" do
    assert CalcAdd.add(999_999_999_999_999_999_999, 1) ==
             1_000_000_000_000_000_000_000

    big = String.to_integer(@hundred_nines)

    assert CalcAdd.add(big, big) ==
             String.to_integer("1" <> String.duplicate("9", 99) <> "8")

    assert CalcAdd.add(big, 1) == String.to_integer("1" <> String.duplicate("0", 100))
  end

  test "handles negative operands" do
    assert CalcAdd.add(-4, 2) == -2
    assert CalcAdd.add(-5, -7) == -12
    assert CalcAdd.add(4, -9) == -5
  end

  test "returns zero when the operands cancel out" do
    assert CalcAdd.add(5, -5) == 0
  end
end
