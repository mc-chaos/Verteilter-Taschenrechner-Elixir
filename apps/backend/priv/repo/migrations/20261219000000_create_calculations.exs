defmodule Backend.Repo.Migrations.CreateCalculations do
  use Ecto.Migration

  def change do
    create table(:calculations, primary_key: false) do
      add :id, :uuid, primary_key: true

      # Operands and results are arbitrary-precision integers (up to 100 digits), so they are stored as text.
      add :left_operand, :text, null: false
      add :right_operand, :text, null: false
      add :operator, :text, null: false
      add :result, :text, null: false
      add :inserted_at, :timestamptz, null: false
    end
  end
end
