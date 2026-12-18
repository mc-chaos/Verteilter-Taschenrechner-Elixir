defmodule Backend.Calculation do
  @moduledoc """
  Persisted calculation row in the `calculations` table.

  The correlation ID (`id`) is unique and is the idempotency key. Operands
  and the result are stored as text because they are arbitrary-precision
  integers of up to 100 digits.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: false}
  schema "calculations" do
    field :left_operand, :string
    field :right_operand, :string
    field :operator, :string
    field :result, :string
    field :inserted_at, :utc_datetime_usec
  end

  @type t :: %__MODULE__{}

  @required_fields [:id, :left_operand, :right_operand, :operator, :result, :inserted_at]

  @doc false
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(calculation, attrs) do
    calculation
    |> cast(attrs, @required_fields)
    |> validate_required(@required_fields)
  end
end
