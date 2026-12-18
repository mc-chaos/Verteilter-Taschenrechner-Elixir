defmodule FrontendTest do
  use ExUnit.Case, async: true

  test "hello/0 returns :world" do
    assert Frontend.hello() == :world
  end
end
