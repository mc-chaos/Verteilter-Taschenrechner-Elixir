defmodule Backend.RedisTest do
  use ExUnit.Case, async: false

  alias Backend.{Calculations, Redis, Server, TestSupport}

  setup do
    TestSupport.reset_database()
    TestSupport.clear_stream()
    :ok
  end

  test "publishes a completed calculation to calculations:results after persisting it" do
    id = Ecto.UUID.generate()

    assert {:ok, %{id: ^id, result: "5"}} =
             Server.calculate("2", "3", "+", id: id, user_id: "user-a")

    assert {:ok, row} = Calculations.get(id)
    assert row.status == "completed"
    assert row.result == "5"

    assert {entry_id, fields} = TestSupport.stream_entry(id)
    assert entry_id =~ ~r/\A\d+-\d+\z/

    assert fields == %{
             "correlation_id" => id,
             "left_operand" => "2",
             "right_operand" => "3",
             "operator" => "+",
             "result" => "5"
           }
  end

  test "publishes results with negative operands and large 100-digit results" do
    id = Ecto.UUID.generate()
    left = String.duplicate("9", 100)
    expected = "1" <> String.duplicate("0", 100)

    assert {:ok, %{id: ^id, result: ^expected}} =
             Server.calculate(left, "1", "+", id: id, user_id: "user-a")

    assert {_entry_id, fields} = TestSupport.stream_entry(id)
    assert fields["result"] == expected
    assert fields["left_operand"] == left
    assert fields["right_operand"] == "1"
    assert fields["operator"] == "+"
  end

  test "does not publish a failed calculation" do
    id = Ecto.UUID.generate()

    TestSupport.with_env(
      %{"CALC_ADD_HOST" => "127.0.0.1", "CALC_ADD_GRPC_PORT" => "1"},
      fn ->
        assert {:error, message} =
                 Server.calculate("2", "3", "+", id: id, user_id: "user-a")

        assert message =~ "could not reach calc_add"

        assert {:ok, row} = Calculations.get(id)
        assert row.status == "failed"
        assert row.error == message
        assert TestSupport.stream_entry(id) == nil
      end
    )
  end

  test "Redis.publish/2 appends all documented fields with an automatic entry id" do
    id = Ecto.UUID.generate()

    assert {:ok, entry_id} =
             Redis.publish(
               %{id: id, left_operand: "10", right_operand: "4", operator: "*"},
               40
             )

    assert entry_id =~ ~r/\A\d+-\d+\z/

    assert {^entry_id, fields} = TestSupport.stream_entry(id)

    assert fields == %{
             "correlation_id" => id,
             "left_operand" => "10",
             "right_operand" => "4",
             "operator" => "*",
             "result" => "40"
           }
  end

  test "exposes the contract stream name and maximum length" do
    assert Redis.stream() == "calculations:results"
    assert Redis.max_length() == 10_000
  end
end
