defmodule Backend.Repo.Migrations.AddStatusAndErrorToCalculations do
  use Ecto.Migration

  def change do
    alter table(:calculations) do
      add(:status, :text, null: false, default: "pending")
      add(:error, :text)
      modify(:result, :text, null: true)
    end
  end
end
