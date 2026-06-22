defmodule CtxTest do
  use ExUnit.Case
  doctest Ctx

  test "greets the world" do
    assert Ctx.hello() == :world
  end
end
