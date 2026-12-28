defmodule CalcProto.ValidationTest do
  use ExUnit.Case, async: true

  alias CalcProto.Validation

  @hundred_nines String.duplicate("9", 100)
  @hundred_one_nines String.duplicate("9", 101)

  describe "parse_operand/2" do
    test "parses positive and negative decimal integers" do
      assert Validation.parse_operand(:left, "7") == {:ok, 7}
      assert Validation.parse_operand(:left, "+7") == {:ok, 7}
      assert Validation.parse_operand(:right, "-7") == {:ok, -7}
      assert Validation.parse_operand(:left, "0007") == {:ok, 7}
    end

    test "accepts 100 digits with and without sign" do
      assert Validation.parse_operand(:left, @hundred_nines) ==
               {:ok, String.to_integer(@hundred_nines)}

      assert Validation.parse_operand(:left, "+" <> @hundred_nines) ==
               {:ok, String.to_integer(@hundred_nines)}

      assert Validation.parse_operand(:right, "-" <> @hundred_nines) ==
               {:ok, -String.to_integer(@hundred_nines)}
    end

    test "rejects 101 digits and names the offending field" do
      assert Validation.parse_operand(:left, @hundred_one_nines) ==
               {:error, "left must have at most 100 digits"}

      assert Validation.parse_operand(:right, "-" <> @hundred_one_nines) ==
               {:error, "right must have at most 100 digits"}
    end

    test "does not count the sign toward the digit limit" do
      assert Validation.parse_operand(:right, "-" <> @hundred_nines) ==
               {:ok, -String.to_integer(@hundred_nines)}

      assert Validation.parse_operand(:left, "+" <> @hundred_one_nines) ==
               {:error, "left must have at most 100 digits"}
    end

    test "rejects non-integer strings and names the field" do
      for value <- [
            "",
            "abc",
            "1.5",
            "1e3",
            "1 2",
            "1_000",
            "0x10",
            "++1",
            "--1",
            "+-1",
            "1-",
            "1\n"
          ] do
        assert Validation.parse_operand(:left, value) == {:error, "left must be an integer"}
        assert Validation.parse_operand(:right, value) == {:error, "right must be an integer"}
      end
    end

    test "rejects non-binary values as integer strings" do
      for value <- [nil, 7, 1.5, :left, ["1"], %{}] do
        assert Validation.parse_operand(:left, value) ==
                 {:error, "left must be an integer string"}

        assert Validation.parse_operand(:right, value) ==
                 {:error, "right must be an integer string"}
      end
    end

    test "rejects zero in every spelling and names the field" do
      for value <- ["0", "-0", "+0", "000", "-0000"] do
        assert Validation.parse_operand(:left, value) == {:error, "left must not be zero"}
        assert Validation.parse_operand(:right, value) == {:error, "right must not be zero"}
      end
    end

    test "enforces the digit limit before the zero rule" do
      value = String.duplicate("0", 101)

      assert Validation.parse_operand(:left, value) ==
               {:error, "left must have at most 100 digits"}
    end

    test "accepts string field names" do
      assert Validation.parse_operand("left", "abc") == {:error, "left must be an integer"}
      assert Validation.parse_operand("right", "0") == {:error, "right must not be zero"}
    end
  end

  describe "parse_operands/2" do
    test "parses both operands" do
      assert Validation.parse_operands("+5", "-3") == {:ok, {5, -3}}

      assert Validation.parse_operands(@hundred_nines, "1") ==
               {:ok, {String.to_integer(@hundred_nines), 1}}
    end

    test "validates the left operand first" do
      assert Validation.parse_operands("abc", "0") == {:error, "left must be an integer"}
      assert Validation.parse_operands("0", "abc") == {:error, "left must not be zero"}
      assert Validation.parse_operands(nil, "2") == {:error, "left must be an integer string"}
    end

    test "names the right operand when only right is invalid" do
      assert Validation.parse_operands("5", "0") == {:error, "right must not be zero"}
      assert Validation.parse_operands("5", "abc") == {:error, "right must be an integer"}
      assert Validation.parse_operands("5", nil) == {:error, "right must be an integer string"}

      assert Validation.parse_operands("5", @hundred_one_nines) ==
               {:error, "right must have at most 100 digits"}
    end
  end
end
