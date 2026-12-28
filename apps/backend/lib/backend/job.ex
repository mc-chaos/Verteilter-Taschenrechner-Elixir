defmodule Backend.Job do
  @moduledoc """
  A validated calculation job.

  Carries the correlation ID, the parsed operands, the operator, the W3C
  trace context and the owning user.
  """

  @type t :: %__MODULE__{
          id: String.t() | nil,
          left: integer() | nil,
          right: integer() | nil,
          operator: String.t() | nil,
          traceparent: String.t() | nil,
          user_id: String.t() | nil
        }

  defstruct [:id, :left, :right, :operator, :traceparent, :user_id]
end
