defmodule Backend.Repo.Migrations.AddStatusAndErrorToCalculations do
  use Ecto.Migration

  def change do
    alter table(:calculations) do
      # A row is written when the job is accepted, before the result exists.
      modify(:result, :text, null: true)
      add(:status, :string, null: false, default: "pending")
      add(:error, :text)
    end
  end
end
