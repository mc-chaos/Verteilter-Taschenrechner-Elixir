defmodule Backend.Calculations do
  @moduledoc """
  Durable store of calculations (PostgreSQL via `Backend.Repo`).

  The row is written when a job is accepted and updated when the worker
  finishes. It therefore exists before the Redis publish, and a result is
  always in the database before it reaches the stream (SPECS FR-016).
  """
  import Ecto.Query, only: [from: 2, where: 3]

  alias Backend.{Calculation, Job, Repo}

  # The history endpoint returns at most this many rows.
  @history_limit 10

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

  @doc """
  Reads one calculation row as a plain map for the result endpoint.

  Returns `{:error, :not_found}` for an unknown or malformed correlation ID.
  """
  @spec get(String.t()) :: {:ok, map()} | {:error, :not_found}
  def get(id) when is_binary(id) do
    with {:ok, uuid} <- Ecto.UUID.cast(id),
         %Calculation{} = calculation <- Repo.get(Calculation, uuid) do
      {:ok, to_json(calculation)}
    else
      _other -> {:error, :not_found}
    end
  end

  @doc """
  Returns the newest calculations as plain maps, capped at 10.

  `exclude_id` removes the current job from the list (the history endpoint
  passes the ID it just polled). An unknown or malformed ID is ignored.
  """
  @spec history(String.t() | nil) :: [map()]
  def history(exclude_id \\ nil) do
    query =
      from(calculation in Calculation,
        order_by: [desc: calculation.inserted_at, desc: calculation.id],
        limit: @history_limit
      )

    query
    |> exclude(exclude_id)
    |> Repo.all()
    |> Enum.map(&to_json/1)
  end

  defp exclude(query, nil), do: query

  defp exclude(query, id) when is_binary(id) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} -> where(query, [calculation], calculation.id != ^uuid)
      :error -> query
    end
  end

  defp to_json(%Calculation{} = calculation) do
    %{
      "id" => calculation.id,
      "left" => calculation.left_operand,
      "right" => calculation.right_operand,
      "operator" => calculation.operator,
      "status" => calculation.status,
      "result" => calculation.result,
      "error" => calculation.error,
      "inserted_at" => iso8601(calculation.inserted_at)
    }
  end

  defp iso8601(%DateTime{} = timestamp), do: DateTime.to_iso8601(timestamp)
  defp iso8601(_timestamp), do: nil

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
