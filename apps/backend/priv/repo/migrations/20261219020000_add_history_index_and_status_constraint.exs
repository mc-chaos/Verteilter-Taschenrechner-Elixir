defmodule Backend.Repo.Migrations.AddHistoryIndexAndStatusConstraint do
  use Ecto.Migration

  def up do
    execute("ALTER TABLE calculations ADD COLUMN user_id text NOT NULL DEFAULT ''")
    execute("ALTER TABLE calculations ALTER COLUMN user_id DROP DEFAULT")

    create(
      index(:calculations, ["inserted_at DESC", "id"], name: :calculations_inserted_at_id_index)
    )

    create(
      index(:calculations, [:user_id, "inserted_at DESC", "id"],
        name: :calculations_user_id_inserted_at_id_index
      )
    )

    execute(
      "ALTER TABLE calculations ADD CONSTRAINT calculations_status_check " <>
        "CHECK (status IN ('pending', 'completed', 'failed'))"
    )
  end

  def down do
    execute("ALTER TABLE calculations DROP CONSTRAINT calculations_status_check")
    drop(index(:calculations, name: :calculations_user_id_inserted_at_id_index))
    drop(index(:calculations, name: :calculations_inserted_at_id_index))
    execute("ALTER TABLE calculations DROP COLUMN user_id")
  end
end
