defmodule Backend.Repo.Migrations.AddUserIdToCalculations do
  use Ecto.Migration

  # Per-user history (E7, TASK-58.4).
  #
  # `user_id` is the verified OIDC `sub` claim of the session that created the
  # row. It is `text` because the subject is an opaque string; there is no
  # `users` table in this project, so the column has no foreign key and only
  # references the identity provider's subject.
  #
  # The pre-M11 rows have no owner. They are deleted here after they were
  # counted; the count is written to the migration log. Back up the table
  # before running this migration on real data:
  #
  #   pg_dump --data-only --table=calculations <connection-string> \
  #     > calculations_pre_m11_backup.sql
  #
  # or, inside psql:
  #
  #   CREATE TABLE calculations_pre_m11_backup AS SELECT * FROM calculations;
  #
  # The backup keeps the anonymous rows; this migration's `down/0` cannot
  # restore them.

  def up do
    alter table(:calculations) do
      add(:user_id, :text)
    end

    # The history query filters by owner and orders by inserted_at DESC, id DESC.
    create(
      index(:calculations, [:user_id, "inserted_at DESC", :id],
        name: :calculations_user_id_inserted_at_id_index
      )
    )

    # Run the queued DDL now: the count below reads the new column.
    flush()

    %{rows: [[count]]} = repo().query!("SELECT count(*) FROM calculations WHERE user_id IS NULL")
    IO.puts("[migration] deleting #{count} pre-M11 anonymous calculation rows (user_id IS NULL)")
    execute("DELETE FROM calculations WHERE user_id IS NULL")

    # After the delete every row has an owner, so the column becomes required.
    alter table(:calculations) do
      modify(:user_id, :text, null: false)
    end
  end

  def down do
    drop(
      index(:calculations, [:user_id, "inserted_at DESC", :id],
        name: :calculations_user_id_inserted_at_id_index
      )
    )

    alter table(:calculations) do
      remove(:user_id)
    end
  end
end
