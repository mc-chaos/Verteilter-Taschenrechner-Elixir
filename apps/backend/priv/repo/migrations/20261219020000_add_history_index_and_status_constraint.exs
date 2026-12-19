defmodule Backend.Repo.Migrations.AddHistoryIndexAndStatusConstraint do
  use Ecto.Migration

  # The history query orders by inserted_at DESC, id DESC and reads only the
  # newest rows. A descending composite index serves that order directly.
  def up do
    create(
      index(:calculations, ["inserted_at DESC", :id], name: :calculations_inserted_at_id_index)
    )

    # The changeset already allows exactly these three values; the constraint
    # enforces the same rule at the database level.
    create(
      constraint(:calculations, :calculations_status_check,
        check: "status IN ('pending', 'completed', 'failed')"
      )
    )
  end

  def down do
    drop(constraint(:calculations, :calculations_status_check))
    execute("DROP INDEX calculations_inserted_at_id_index")
  end
end
