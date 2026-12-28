defmodule CalcDivPropertyTest do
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

  defp nonzero_integer do
    StreamData.map(
      StreamData.tuple({StreamData.member_of([-1, 1]), digit_string()}),
      fn {sign, digits} -> sign * String.to_integer(digits) end
    )
  end

  defp sign(number) when number > 0, do: 1
  defp sign(number) when number < 0, do: -1
  defp sign(_number), do: 0

  property "divide/2 truncates toward zero with a remainder smaller than the divisor" do
    check all(
            left <- arbitrary_integer(),
            right <- nonzero_integer(),
            max_runs: 150
          ) do
      quotient = CalcDiv.divide(left, right)
      remainder = left - right * quotient

      assert abs(remainder) < abs(right)
      assert remainder == 0 or sign(remainder) == sign(left)
      assert quotient == 0 or sign(quotient) == sign(left) * sign(right)
    end
  end

  property "divide/2 changes sign with either operand sign" do
    check all(
            left <- arbitrary_integer(),
            right <- nonzero_integer(),
            max_runs: 100
          ) do
      quotient = CalcDiv.divide(left, right)

      assert CalcDiv.divide(-left, right) == -quotient
      assert CalcDiv.divide(left, -right) == -quotient
    end
  end
end
