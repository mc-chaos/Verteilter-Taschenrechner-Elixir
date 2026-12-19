defmodule Backend.Calculations do
  @moduledoc """
  Durable store of calculations (PostgreSQL via `Backend.Repo`).

  The row is written when a job is accepted and updated when the worker
  finishes. It therefore exists before the Redis publish, and a result is
  always in the database before it reaches the stream (SPECS FR-016).
  """
  alias Backend.{Calculation, Job, Repo}

  @doc """
  Inserts one calculation row for an accepted job with status `"pending"`.
  """
  @spec accept(Job.t()) :: {:ok, Calculation.t()} | {:error, Ecto.Changeset.t()}
  def accept(%Job{} = job) do
    %Calculation{}
    |> Calculation.changeset(%{
      id: job.id,
      left_operand: Integer.to_string(job.left),
      right_operand: Integer.to_string(job.right),
      operator: job.operator,
      status: "pending",
      inserted_at: DateTime.utc_now() |> DateTime.truncate(:microsecond)
    })
    |> Repo.insert()
  end

  @doc """
  Marks an accepted row as `"completed"` and stores the result.
  """
  @spec complete(String.t(), integer()) ::
          {:ok, Calculation.t()} | {:error, Ecto.Changeset.t() | :not_found}
  def complete(id, result) when is_integer(result) do
    update(id, %{status: "completed", result: Integer.to_string(result), error: nil})
  end

  @doc """
  Marks an accepted row as `"failed"` and stores the error message.
  """
  @spec fail(String.t(), String.t()) ::
          {:ok, Calculation.t()} | {:error, Ecto.Changeset.t() | :not_found}
  def fail(id, message) when is_binary(message) do
    update(id, %{status: "failed", error: message})
  end

  defp update(id, attrs) do
    case Repo.get(Calculation, id) do
      nil ->
        {:error, :not_found}

      calculation ->
        calculation
        |> Calculation.changeset(attrs)
        |> Repo.update()
    end
  end
end
