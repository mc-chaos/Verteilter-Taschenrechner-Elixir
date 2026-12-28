defmodule Backend.Calculation do
  @moduledoc """
  Ecto schema of the `calculations` table.

  A row carries the calculation lifecycle in `status` (`"pending"`,
  `"completed"`, `"failed"`), an optional `result` and an optional `error`.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @statuses ~w(pending completed failed)

  @primary_key {:id, :binary_id, autogenerate: false}
  schema "calculations" do
    field(:left_operand, :string)
    field(:right_operand, :string)
    field(:operator, :string)
    field(:result, :string)
    field(:status, :string, default: "pending")
    field(:error, :string)
    field(:user_id, :string)

    timestamps(updated_at: false, type: :utc_datetime_usec)
  end

  @doc """
  Casts and validates the attributes of a calculation row.

  The status is limited to `"pending"`, `"completed"` and `"failed"`; a
  completed row requires a result and a failed row requires an error.
  """
  @spec changeset(%__MODULE__{}, map()) :: Ecto.Changeset.t()
  def changeset(%__MODULE__{} = calculation, attrs) do
    calculation
    |> cast(attrs, [
      :id,
      :left_operand,
      :right_operand,
      :operator,
      :result,
      :status,
      :error,
      :user_id
    ])
    |> validate_required([:id, :left_operand, :right_operand, :operator, :status, :user_id])
    |> validate_inclusion(:status, @statuses)
    |> validate_status_payload()
  end

  defp validate_status_payload(changeset) do
    case get_field(changeset, :status) do
      "completed" ->
        validate_required(changeset, [:result], message: "is required when status is completed")

      "failed" ->
        validate_required(changeset, [:error], message: "is required when status is failed")

      _ ->
        changeset
    end
  end
end
