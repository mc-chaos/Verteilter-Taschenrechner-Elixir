defmodule Backend.Calculations do
  @moduledoc """
  Durable store of calculations (PostgreSQL via Backend.Repo).

  The row is written when a job is accepted and updated when the worker
  finishes. It therefore exists before the Redis publish, and a result is
  always in the database before it reaches the stream (SPECS FR-016).

  ## Ownership

  Every row carries the OIDC subject of its creator in `user_id` (E7). Reads
  are scoped by an *actor*: a map with `:subject` and `:roles` (both from the
  verified session, E5) or `nil` for an unauthenticated internal caller.

    * A normal user sees only rows whose `user_id` equals their subject.
    * An admin (`"admin"` in the roles) sees every row.
    * The JSON of a row includes `user_id` only for an admin; other users get
      the row without the owner field.
  """
  import Ecto.Query, only: [from: 2, where: 3]

  alias Backend.{Calculation, Job, Repo}

  @type actor :: %{subject: String.t() | nil, roles: [String.t()]} | nil

  # The history endpoint returns at most this many rows.
  @history_limit 10

  @doc """
  Inserts one calculation row for an accepted job with status `"pending"`.

  The row inherits `user_id` from the job.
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
      user_id: job.user_id,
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

  The row must belong to the actor: a normal user only sees their own rows, an
  admin sees all. Returns `{:error, :not_found}` for an unknown or malformed
  correlation ID and for a row of another user.
  """
  @spec get(String.t(), actor()) :: {:ok, map()} | {:error, :not_found}
  def get(id, actor \\ nil) when is_binary(id) do
    with {:ok, uuid} <- Ecto.UUID.cast(id),
         %Calculation{} = calculation <- Repo.get(Calculation, uuid),
         :ok <- authorize(calculation, actor) do
      {:ok, to_json(calculation, actor)}
    else
      _other -> {:error, :not_found}
    end
  end

  @doc """
  Returns the newest calculations as plain maps, capped at 10.

  `exclude_id` removes the current job from the list (the history endpoint
  passes the ID it just polled). An unknown or malformed ID is ignored.

  The list is scoped to the actor: a normal user sees only their own rows, an
  admin sees every row.
  """
  @spec history(String.t() | nil, actor()) :: [map()]
  def history(exclude_id \\ nil, actor \\ nil) do
    query =
      from(calculation in Calculation,
        order_by: [desc: calculation.inserted_at, desc: calculation.id],
        limit: @history_limit
      )

    query
    |> scope(actor)
    |> exclude(exclude_id)
    |> Repo.all()
    |> Enum.map(&to_json(&1, actor))
  end

  defp scope(query, actor) do
    if admin?(actor) do
      query
    else
      case subject(actor) do
        nil -> where(query, [calculation], is_nil(calculation.user_id))
        subject -> where(query, [calculation], calculation.user_id == ^subject)
      end
    end
  end

  defp authorize(calculation, actor) do
    if admin?(actor) or calculation.user_id == subject(actor) do
      :ok
    else
      {:error, :not_found}
    end
  end

  defp exclude(query, nil), do: query

  defp exclude(query, id) when is_binary(id) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} -> where(query, [calculation], calculation.id != ^uuid)
      :error -> query
    end
  end

  defp to_json(%Calculation{} = calculation, actor) do
    entry = %{
      "id" => calculation.id,
      "left" => calculation.left_operand,
      "right" => calculation.right_operand,
      "operator" => calculation.operator,
      "status" => calculation.status,
      "result" => calculation.result,
      "error" => calculation.error,
      "inserted_at" => iso8601(calculation.inserted_at)
    }

    if admin?(actor), do: Map.put(entry, "user_id", calculation.user_id), else: entry
  end

  defp admin?(actor), do: "admin" in roles(actor)

  defp roles(%{roles: roles}) when is_list(roles), do: roles
  defp roles(_actor), do: []

  defp subject(%{subject: subject}) when is_binary(subject), do: subject
  defp subject(_actor), do: nil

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
