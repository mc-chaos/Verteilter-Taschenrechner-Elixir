defmodule Backend.Calculation do
  @moduledoc """
  Persisted calculation row in the `calculations` table.

  The correlation ID (`id`) is unique and is the idempotency key. Operands
  and the result are stored as text because they are arbitrary-precision
  integers of up to 100 digits.

  A row is inserted when the job is accepted and carries its lifecycle in
  `status`: `"pending"` after acceptance, `"completed"` once the result is
  stored and `"failed"` with an `error` message otherwise.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: false}
  schema "calculations" do
    field(:left_operand, :string)
    field(:right_operand, :string)
    field(:operator, :string)
    field(:result, :string)
    field(:status, :string, default: "pending")
    field(:error, :string)
    # OIDC subject of the session that created the row (E7).
    field(:user_id, :string)
    field(:inserted_at, :utc_datetime_usec)
  end

  @type t :: %__MODULE__{}

  @statuses ["pending", "completed", "failed"]

  @fields [
    :id,
    :left_operand,
    :right_operand,
    :operator,
    :result,
    :status,
    :error,
    :user_id,
    :inserted_at
  ]

  @required_fields [:id, :left_operand, :right_operand, :operator, :status, :inserted_at]

  @doc false
  @spec changeset(t(), map()) :: Ecto.Changeset.t()
  def changeset(calculation, attrs) do
    calculation
    |> cast(attrs, @fields)
    |> validate_required(@required_fields)
    |> validate_inclusion(:status, @statuses)
    |> validate_status_payload()
  end

  # A completed row carries the result, a failed row carries the reason.
  defp validate_status_payload(changeset) do
    case get_field(changeset, :status) do
      "completed" -> validate_required(changeset, [:result])
      "failed" -> validate_required(changeset, [:error])
      _ -> changeset
    end
  end
end
