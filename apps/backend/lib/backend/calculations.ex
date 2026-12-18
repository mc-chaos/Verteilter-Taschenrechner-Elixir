defmodule Backend.Calculations do
  @moduledoc """
  Durable store of calculations (PostgreSQL via `Backend.Repo`).

  `persist/2` runs before the Redis publish in `Backend.Server`, so a result
  is always in the database before it reaches the stream (SPECS FR-016).
  """
  alias Backend.{Calculation, Job, Repo}

  @doc """
  Inserts one calculation row for a finished job.
  """
  @spec persist(Job.t(), integer()) ::
          {:ok, Calculation.t()} | {:error, Ecto.Changeset.t()}
  def persist(%Job{} = job, result) when is_integer(result) do
    %Calculation{}
    |> Calculation.changeset(%{
      id: job.id,
      left_operand: Integer.to_string(job.left),
      right_operand: Integer.to_string(job.right),
      operator: job.operator,
      result: Integer.to_string(result),
      inserted_at: DateTime.utc_now() |> DateTime.truncate(:microsecond)
    })
    |> Repo.insert()
  end
end
