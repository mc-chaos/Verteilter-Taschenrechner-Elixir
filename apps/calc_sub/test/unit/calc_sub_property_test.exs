defmodule CalcSubPropertyTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  defp digit_string do
    StreamData.list_of(digits(), min_length: 1, max_length: 100)
    |> StreamData.filter(&Enum.any?(&1, fn digit -> digit != "0" end))
    |> StreamData.map(&Enum.join/1)
  end

  defp digits do
    StreamData.member_of(Enum.map(0..9, &Integer.to_string/1))
  end

  defp arbitrary_integer do
    StreamData.one_of([
      StreamData.integer(),
      StreamData.map(
        StreamData.tuple({StreamData.member_of([-1, 1]), digit_string()}),
        fn {sign, digits} -> sign * String.to_integer(digits) end
      )
    ])
  end

  property "subtract/2 returns the exact difference of arbitrary-precision integers" do
    check all(
            left <- arbitrary_integer(),
            right <- arbitrary_integer(),
            max_runs: 150
          ) do
      assert CalcSub.subtract(left, right) == left - right
    end
  end

  property "subtract/2 is the inverse of addition" do
    check all(
            left <- arbitrary_integer(),
            right <- arbitrary_integer(),
            max_runs: 100
          ) do
      assert CalcSub.subtract(left, right) + right == left
    end
  end
end
