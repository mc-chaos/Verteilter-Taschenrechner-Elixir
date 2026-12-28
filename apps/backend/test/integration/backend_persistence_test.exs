defmodule Backend.PersistenceTest do
  use ExUnit.Case, async: false

  alias Backend.{Calculation, Calculations, Job, Repo, TestSupport}

  setup do
    TestSupport.reset_database()
    :ok
  end

  describe "Calculations.accept/1" do
    test "inserts a pending row with correlation id, operands, operator and user id" do
      id = Ecto.UUID.generate()

      assert {:ok, row} =
               Calculations.accept(%{
                 id: id,
                 left: "2",
                 right: "3",
                 operator: "+",
                 user_id: "user-a"
               })

      assert row.id == id
      assert row.left_operand == "2"
      assert row.right_operand == "3"
      assert row.operator == "+"
      assert row.status == "pending"
      assert row.result == nil
      assert row.error == nil
      assert row.user_id == "user-a"
      assert %DateTime{} = row.inserted_at
    end

    test "accepts a Backend.Job and generates a UUIDv4 when the id is missing" do
      job = %Job{left: 2, right: 3, operator: "+", user_id: "user-a"}

      assert {:ok, row} = Calculations.accept(job)
      assert {:ok, uuid} = Ecto.UUID.cast(row.id)
      assert uuid == row.id
      assert row.status == "pending"
      assert row.left_operand == "2"
      assert row.right_operand == "3"
      assert row.user_id == "user-a"
    end

    test "defaults a missing user id to anonymous" do
      assert {:ok, row} =
               Calculations.accept(%{left: "2", right: "3", operator: "+"})

      assert row.user_id == "anonymous"
      assert TestSupport.fetch_schema!(row.id).user_id == "anonymous"
    end
  end

  describe "status transitions" do
    test "pending to completed stores the result and exposes the row map" do
      id = Ecto.UUID.generate()
      TestSupport.accepted_row!(id: id, user_id: "user-a")

      assert {:ok, completed} = Calculations.complete(id, 5)
      assert completed.status == "completed"
      assert completed.result == "5"
      assert completed.error == nil

      assert {:ok, row} = Calculations.get(id)

      assert row == %{
               id: id,
               left: "2",
               right: "3",
               operator: "+",
               status: "completed",
               result: "5",
               error: nil,
               inserted_at: DateTime.to_iso8601(completed.inserted_at),
               user_id: "user-a"
             }
    end

    test "pending to failed stores the error and leaves no result" do
      id = Ecto.UUID.generate()
      TestSupport.accepted_row!(id: id, user_id: "user-a")

      assert {:ok, failed} = Calculations.fail(id, "calc_sub unreachable")
      assert failed.status == "failed"
      assert failed.error == "calc_sub unreachable"
      assert failed.result == nil

      assert {:ok, row} = Calculations.get(id)
      assert row.status == "failed"
      assert row.result == nil
      assert row.error == "calc_sub unreachable"
    end

    test "complete/2 and fail/2 return not_found for unknown or malformed ids" do
      assert Calculations.complete(Ecto.UUID.generate(), "1") == {:error, :not_found}
      assert Calculations.fail(Ecto.UUID.generate(), "boom") == {:error, :not_found}
      assert Calculations.complete("not-a-uuid", "1") == {:error, :not_found}
      assert Calculations.fail("not-a-uuid", "boom") == {:error, :not_found}
      assert Calculations.get("not-a-uuid") == {:error, :not_found}
      assert Calculations.get(Ecto.UUID.generate()) == {:error, :not_found}
    end
  end

  describe "Calculation.changeset/2" do
    test "accepts pending, completed and failed payloads" do
      base = %{
        id: Ecto.UUID.generate(),
        left_operand: "2",
        right_operand: "3",
        operator: "+",
        user_id: "user-a"
      }

      assert Calculation.changeset(%Calculation{}, Map.put(base, :status, "pending")).valid?

      assert Calculation.changeset(
               %Calculation{},
               Map.merge(base, %{status: "completed", result: "5"})
             ).valid?

      assert Calculation.changeset(
               %Calculation{},
               Map.merge(base, %{status: "failed", error: "boom"})
             ).valid?
    end

    test "rejects an unknown status" do
      changeset =
        Calculation.changeset(%Calculation{}, %{
          id: Ecto.UUID.generate(),
          left_operand: "2",
          right_operand: "3",
          operator: "+",
          status: "bogus",
          user_id: "user-a"
        })

      refute changeset.valid?
      assert {"is invalid", [validation: :inclusion, enum: _]} = changeset.errors[:status]
    end

    test "requires a result for completed and an error for failed" do
      base = %{
        id: Ecto.UUID.generate(),
        left_operand: "2",
        right_operand: "3",
        operator: "+",
        user_id: "user-a"
      }

      completed = Calculation.changeset(%Calculation{}, Map.put(base, :status, "completed"))
      refute completed.valid?

      assert {"is required when status is completed", _opts} = completed.errors[:result]

      failed = Calculation.changeset(%Calculation{}, Map.put(base, :status, "failed"))
      refute failed.valid?
      assert {"is required when status is failed", _opts} = failed.errors[:error]
    end

    test "requires id, operands, operator and user_id" do
      changeset = Calculation.changeset(%Calculation{}, %{status: "pending"})
      refute changeset.valid?

      for field <- [:id, :left_operand, :right_operand, :operator, :user_id] do
        assert {"can't be blank", [validation: :required]} = changeset.errors[field]
      end
    end
  end

  describe "database constraints and indexes" do
    @insert_sql """
    INSERT INTO calculations
      (id, left_operand, right_operand, operator, result, status, error, user_id, inserted_at)
    VALUES ($1, '2', '3', '+', NULL, $2, NULL, $3, now())
    """

    test "rejects a row with a NULL user_id" do
      error =
        assert_raise Postgrex.Error, fn ->
          Repo.query!(@insert_sql, [Ecto.UUID.dump!(Ecto.UUID.generate()), "pending", nil])
        end

      assert error.postgres.code == :not_null_violation
      assert error.postgres.column == "user_id"
    end

    test "rejects an unknown status through the check constraint" do
      error =
        assert_raise Postgrex.Error, fn ->
          Repo.query!(@insert_sql, [Ecto.UUID.dump!(Ecto.UUID.generate()), "bogus", "user-a"])
        end

      assert error.postgres.code == :check_violation
      assert error.postgres.constraint == "calculations_status_check"
    end

    test "has the history indexes and the status check constraint" do
      assert {:ok, %{rows: index_rows}} =
               Repo.query(
                 "SELECT indexname::text FROM pg_indexes " <>
                   "WHERE schemaname = current_schema() AND tablename = 'calculations'"
               )

      indexes = List.flatten(index_rows)
      assert "calculations_inserted_at_id_index" in indexes
      assert "calculations_user_id_inserted_at_id_index" in indexes

      assert {:ok, %{rows: constraint_rows}} =
               Repo.query(
                 "SELECT conname::text FROM pg_constraint " <>
                   "WHERE conrelid = 'calculations'::regclass AND contype = 'c'"
               )

      assert "calculations_status_check" in List.flatten(constraint_rows)
    end
  end
end
