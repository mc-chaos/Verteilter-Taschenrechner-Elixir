defmodule BackendTest do
  use ExUnit.Case, async: true

  test "hello/0 returns :world" do
    assert Backend.hello() == :world
  end
end
