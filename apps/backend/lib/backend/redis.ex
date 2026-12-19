defmodule Backend.Redis do
  @moduledoc """
  Publishes finished calculations to the Redis stream `calculations:results`.

  Only `Backend.Server` calls this, and only after the row is committed to
  PostgreSQL (durable ordering, SPECS FR-016). The stream is bounded to about
  10,000 entries with an approximate `MAXLEN`; PostgreSQL remains the durable
  record. The connection is registered as `Backend.RedisConnection` and
  configured from `config :backend, :redis` (host and port from the runtime
  environment).
  """

  alias Backend.Job

  @stream "calculations:results"
  @max_length 10_000

  @doc """
  Appends one result to the stream. Returns the Redix reply.
  """
  @spec publish(Job.t(), integer()) :: {:ok, String.t()} | {:error, term()}
  def publish(%Job{} = job, result) when is_integer(result) do
    fields = [
      "correlation_id",
      job.id,
      "left_operand",
      Integer.to_string(job.left),
      "right_operand",
      Integer.to_string(job.right),
      "operator",
      job.operator,
      "result",
      Integer.to_string(result)
    ]

    attributes = %{"db.system" => "redis", "correlation.id" => job.id}

    :otel_tracer.with_span(
      :opentelemetry.get_tracer(),
      "backend.redis.publish",
      %{attributes: attributes},
      fn _span_ctx ->
        Redix.command(Backend.RedisConnection, [
          "XADD",
          @stream,
          "MAXLEN",
          "~",
          Integer.to_string(@max_length),
          "*"
          | fields
        ])
      end
    )
  end
end
