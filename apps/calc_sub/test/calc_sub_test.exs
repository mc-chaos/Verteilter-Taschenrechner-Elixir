defmodule CalcSubTest do
  use ExUnit.Case, async: true

  test "hello/0 returns :world" do
    assert CalcSub.hello() == :world
  end
end
