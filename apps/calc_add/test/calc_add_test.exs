defmodule CalcAddTest do
  use ExUnit.Case, async: true

  test "hello/0 returns :world" do
    assert CalcAdd.hello() == :world
  end
end
