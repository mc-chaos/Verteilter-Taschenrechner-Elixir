defmodule CalcProto.ValidationPropertyTest do
  use ExUnit.Case, async: true
  use ExUnitProperties

  alias CalcProto.Validation

  defp digits do
    StreamData.member_of(Enum.map(0..9, &Integer.to_string/1))
  end

  defp nonzero_digit_string do
    StreamData.list_of(digits(), min_length: 1, max_length: 100)
    |> StreamData.filter(&Enum.any?(&1, fn digit -> digit != "0" end))
    |> StreamData.map(&Enum.join/1)
  end

  defp valid_operand do
    StreamData.tuple({StreamData.member_of(["", "+", "-"]), nonzero_digit_string()})
    |> StreamData.map(fn {sign, digits} -> sign <> digits end)
  end

  defp too_long_operand do
    digit_list =
      StreamData.list_of(digits(), length: 101)
      |> StreamData.filter(&Enum.any?(&1, fn digit -> digit != "0" end))

    StreamData.tuple({StreamData.member_of(["", "+", "-"]), digit_list})
    |> StreamData.map(fn {sign, digits} -> sign <> Enum.join(digits) end)
  end

  defp zero_operand do
    StreamData.tuple({StreamData.member_of(["", "+", "-"]), StreamData.integer(1..100)})
    |> StreamData.map(fn {sign, count} -> sign <> String.duplicate("0", count) end)
  end

  property "parse_operand/2 accepts non-zero integers with at most 100 digits" do
    check all(operand <- valid_operand(), max_runs: 150) do
      assert Validation.parse_operand(:left, operand) == {:ok, String.to_integer(operand)}
      assert Validation.parse_operand(:right, operand) == {:ok, String.to_integer(operand)}
    end
  end

  property "parse_operand/2 rejects integers with more than 100 digits" do
    check all(operand <- too_long_operand(), max_runs: 100) do
      assert Validation.parse_operand(:left, operand) ==
               {:error, "left must have at most 100 digits"}

      assert Validation.parse_operand(:right, operand) ==
               {:error, "right must have at most 100 digits"}
    end
  end

  property "parse_operand/2 rejects zero in every spelling" do
    check all(operand <- zero_operand(), max_runs: 100) do
      assert Validation.parse_operand(:left, operand) == {:error, "left must not be zero"}
      assert Validation.parse_operand(:right, operand) == {:error, "right must not be zero"}
    end
  end
end
