defmodule Backend.CalculatorTest do
  use ExUnit.Case, async: true

  alias Backend.Calculator

  describe "dispatch/3" do
    test "routes + to addition" do
      assert Calculator.dispatch("+", 2, 3) == {:ok, 5}
    end

    test "routes - to subtraction" do
      assert Calculator.dispatch("-", 2, 3) == {:ok, -1}
    end

    test "routes * to multiplication" do
      assert Calculator.dispatch("*", 2, 3) == {:ok, 6}
    end

    test "routes / to truncating division" do
      assert Calculator.dispatch("/", 6, 2) == {:ok, 3}
    end

    test "returns an error tuple for an unknown operator" do
      assert Calculator.dispatch("%", 2, 3) == {:error, "unsupported operator: %"}
    end
  end
end
