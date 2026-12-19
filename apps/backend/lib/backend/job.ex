defmodule Backend.Job do
  @moduledoc """
  A validated calculation job.

  `id` is the UUIDv4 correlation ID. It is created when the job is accepted,
  stored in the database row and carried in the Redis stream entry.

  `traceparent` is the W3C trace context injected by the frontend. It is not
  persisted; the backend only uses it to continue the trace in the worker
  process and in the called `calc_*` application.

  `user_id` is the OIDC subject of the authenticated session that submitted
  the job. It is persisted on the calculation row so the history stays
  per-user.
  """

  @enforce_keys [:id, :left, :right, :operator]
  defstruct [:id, :left, :right, :operator, :traceparent, :user_id]

  @type traceparent :: [{String.t(), String.t()}] | nil

  @type t :: %__MODULE__{
          id: String.t(),
          left: integer(),
          right: integer(),
          operator: String.t(),
          traceparent: traceparent(),
          user_id: String.t() | nil
        }
end
