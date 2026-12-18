defmodule Backend.Job do
  @moduledoc """
  A validated calculation job.

  `id` is the UUIDv4 correlation ID. It is created when the job is accepted,
  stored in the database row and carried in the Redis stream entry.
  """

  @enforce_keys [:id, :left, :right, :operator]
  defstruct [:id, :left, :right, :operator]

  @type t :: %__MODULE__{
          id: String.t(),
          left: integer(),
          right: integer(),
          operator: String.t()
        }
end
