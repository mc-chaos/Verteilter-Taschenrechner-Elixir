defmodule Backend.Calculations do
  @moduledoc """
  Persistence operations for the `calculations` table.

  A row is inserted with `status = "pending"` when a job is accepted, then
  updated to `"completed"` with the result or `"failed"` with the error.
  `get/1` and `history/1` return maps with the fields exposed by the API.
  """

  import Ecto.Query

  alias Backend.{Calculation, Job, Repo}

  @default_limit 10

  @doc """
  Inserts a pending row for a job.

  Accepts a `Backend.Job` or a map with `id`, operands, `operator` and
  `user_id`. A missing correlation ID is generated as a UUIDv4.
  """
  @spec accept(Job.t() | map() | keyword()) ::
          {:ok, Calculation.t()} | {:error, Ecto.Changeset.t() | term()}
  def accept(%Job{} = job) do
    accept(%{
      id: job.id,
      left: job.left,
      right: job.right,
      operator: job.operator,
      user_id: job.user_id
    })
  end

  def accept(attrs) when is_list(attrs), do: accept(Map.new(attrs))

  def accept(attrs) when is_map(attrs) do
    id = fetch(attrs, [:id, :correlation_id]) || Ecto.UUID.generate()
    left = fetch(attrs, [:left_operand, :left])
    right = fetch(attrs, [:right_operand, :right])
    operator = fetch(attrs, [:operator])
    user_id = fetch(attrs, [:user_id]) || "anonymous"

    %Calculation{}
    |> Calculation.changeset(%{
      id: id,
      left_operand: text(left),
      right_operand: text(right),
      operator: operator,
      status: "pending",
      result: nil,
      error: nil,
      user_id: user_id
    })
    |> Repo.insert()
  end

  @doc "Marks a calculation as completed with the given result."
  @spec complete(String.t(), integer() | String.t()) ::
          {:ok, Calculation.t()} | {:error, term()}
  def complete(id, result) do
    with {:ok, calculation} <- fetch_row(id) do
      calculation
      |> Calculation.changeset(%{
        status: "completed",
        result: text(result),
        error: nil
      })
      |> Repo.update()
    end
  end

  @doc "Marks a calculation as failed with the given error message."
  @spec fail(String.t(), String.t()) :: {:ok, Calculation.t()} | {:error, term()}
  def fail(id, message) do
    with {:ok, calculation} <- fetch_row(id) do
      calculation
      |> Calculation.changeset(%{
        status: "failed",
        error: to_string(message),
        result: nil
      })
      |> Repo.update()
    end
  end

  @doc """
  Returns one persisted calculation as a map.

  When `user_id` is present, only a row owned by that user is returned; a
  foreign row is indistinguishable from an unknown one (`{:error, :not_found}`).
  An empty or `nil` owner skips the owner filter (admin/legacy reads).
  Returns `{:error, :not_found}` for an unknown or malformed ID.
  """
  @spec get(String.t()) :: {:ok, map()} | {:error, :not_found}
  def get(id), do: get(id, nil)

  @spec get(String.t(), String.t() | nil) :: {:ok, map()} | {:error, :not_found}
  def get(id, user_id) do
    with {:ok, calculation} <- fetch_row(id, presence(user_id)) do
      {:ok, to_map(calculation)}
    end
  end

  @doc """
  Returns the recent calculations, newest first (default 10).

  Options: `:user_id` restricts to one user, `:exclude_id` omits one row and
  `:limit` overrides the default of 10.
  """
  @spec history(keyword() | map() | String.t()) :: [map()]
  def history(opts \\ [])

  def history(user_id) when is_binary(user_id), do: history(user_id: user_id)
  def history(%{} = opts), do: history(Map.to_list(opts))

  def history(opts) when is_list(opts) do
    user_id = presence(Keyword.get(opts, :user_id))
    exclude_id = Keyword.get(opts, :exclude_id) || Keyword.get(opts, :exclude)
    limit = normalize_limit(Keyword.get(opts, :limit, @default_limit))

    Calculation
    |> order_by([c], desc: c.inserted_at, desc: c.id)
    |> limit(^limit)
    |> maybe_filter_user(user_id)
    |> maybe_exclude(exclude_id)
    |> Repo.all()
    |> Enum.map(&to_map/1)
  end

  @doc "Convenience variant of `history/1` with the user ID as first argument."
  @spec history(String.t() | nil, keyword()) :: [map()]
  def history(user_id, opts) when is_list(opts) do
    history(Keyword.put(opts, :user_id, user_id))
  end

  defp fetch_row(id), do: fetch_row(id, nil)

  defp fetch_row(id, user_id) do
    case cast_uuid(id) do
      {:ok, uuid} ->
        query =
          Calculation
          |> where([c], c.id == ^uuid)
          |> maybe_filter_user(user_id)

        case Repo.one(query) do
          nil -> {:error, :not_found}
          calculation -> {:ok, calculation}
        end

      :error ->
        {:error, :not_found}
    end
  end

  defp cast_uuid(id) when is_binary(id) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} -> {:ok, uuid}
      :error -> :error
    end
  end

  defp cast_uuid(_), do: :error

  defp maybe_filter_user(query, nil), do: query

  defp maybe_filter_user(query, user_id) do
    where(query, [c], c.user_id == ^user_id)
  end

  defp maybe_exclude(query, nil), do: query

  defp maybe_exclude(query, exclude_id) do
    case cast_uuid(exclude_id) do
      {:ok, uuid} -> where(query, [c], c.id != ^uuid)
      :error -> query
    end
  end

  defp normalize_limit(limit) when is_integer(limit) and limit > 0, do: limit
  defp normalize_limit(_), do: @default_limit

  defp presence(nil), do: nil
  defp presence(""), do: nil
  defp presence(value), do: value

  @doc "Maps a persisted calculation to the row map exposed by reads."
  @spec to_map(Calculation.t()) :: map()
  def to_map(%Calculation{} = calculation) do
    %{
      id: calculation.id,
      left: calculation.left_operand,
      right: calculation.right_operand,
      operator: calculation.operator,
      status: calculation.status,
      result: calculation.result,
      error: calculation.error,
      inserted_at: format_timestamp(calculation.inserted_at),
      user_id: calculation.user_id
    }
  end

  defp format_timestamp(nil), do: nil
  defp format_timestamp(%DateTime{} = dt), do: DateTime.to_iso8601(dt)
  defp format_timestamp(%NaiveDateTime{} = dt), do: NaiveDateTime.to_iso8601(dt)
  defp format_timestamp(other), do: to_string(other)

  defp text(nil), do: nil
  defp text(value) when is_binary(value), do: value
  defp text(value) when is_integer(value), do: Integer.to_string(value)
  defp text(value), do: to_string(value)

  defp fetch(map, keys) do
    Enum.find_value(keys, fn key ->
      case Map.fetch(map, key) do
        {:ok, nil} -> nil
        {:ok, value} -> value
        :error -> Map.get(map, to_string(key)) |> non_empty()
      end
    end)
  end

  defp non_empty(nil), do: nil
  defp non_empty(""), do: nil
  defp non_empty(value), do: value
end
