defmodule Backend.Server do
  @moduledoc """
  Entry point for calculation jobs and the bounded worker pool.

  The pool runs at most two jobs at the same time in M1 (the specification
  targets 16 workers and 128 pending jobs later) and keeps up to 128 jobs
  waiting; a job beyond that is rejected instead of growing the queue
  without bound.

  Flow of one accepted job:

    1. `Backend.Validation` checks the input. Invalid input is answered with
       `{:error, message}` (the documented 400 path) and creates no job.
    2. A UUIDv4 correlation ID is generated and the row is inserted with
       status `"pending"` (`Backend.Calculations.accept/1`).
    3. A worker calls `Backend.Calculator` (the matching `calc_*` app),
       marks the row `"completed"` with the result and only then publishes
       it with `Backend.Redis`. A failure marks the row `"failed"` with the
       error message; nothing is published to the stream.
  """
  use GenServer
  require Logger

  alias Backend.{Calculations, Calculator, Job, Redis, Telemetry, Validation}

  @max_workers 2
  @max_pending 128
  @call_timeout 5_000

  @doc """
  Submits a calculation.

  Returns `{:ok, %{id: correlation_id, result: result}}` or
  `{:error, message}` for invalid input or a full backend.

  `traceparent` is the optional W3C trace context of the caller (a carrier
  as produced by `Backend.Telemetry.inject/0`). It is carried into the
  worker process so the backend and the `calc_*` app continue the trace.
  """
  @spec calculate(term(), term(), term(), Backend.Job.traceparent()) ::
          {:ok, %{id: String.t(), result: String.t()}} | {:error, String.t()}
  def calculate(left, right, operator, traceparent \\ nil) do
    GenServer.call(
      __MODULE__,
      {:calculate, left, right, operator, traceparent},
      @call_timeout
    )
  end

  @doc false
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(_opts) do
    {:ok, %{running: %{}, queue: :queue.new()}}
  end

  @impl true
  def handle_call({:calculate, left, right, operator, traceparent}, from, state) do
    case Validation.validate(left, right, operator) do
      {:ok, {left, right, operator}} ->
        job = %Job{
          id: Ecto.UUID.generate(),
          left: left,
          right: right,
          operator: operator,
          traceparent: traceparent
        }

        cond do
          map_size(state.running) < @max_workers ->
            accept_and_start(job, from, state)

          :queue.len(state.queue) < @max_pending ->
            accept_and_enqueue(job, from, state)

          true ->
            {:reply, {:error, "backend is busy, try again later"}, state}
        end

      {:error, message} ->
        {:reply, {:error, message}, state}
    end
  end

  @impl true
  def handle_info({ref, result}, state) when is_reference(ref) do
    Process.demonitor(ref, [:flush])
    {:noreply, finish(ref, result, state)}
  end

  def handle_info({:DOWN, ref, :process, _pid, reason}, state) do
    case Map.fetch(state.running, ref) do
      {:ok, {_from, job_id}} ->
        Logger.error("calculation worker crashed: #{inspect(reason)}")
        mark_failed(job_id, "calculation failed")
        {:noreply, finish(ref, {:error, "calculation failed"}, state)}

      :error ->
        {:noreply, state}
    end
  end

  # The row is written only for a job that is really accepted, so a rejected
  # request never leaves a pending row behind.
  defp accept_and_start(job, from, state) do
    case Calculations.accept(job) do
      {:ok, _calculation} -> {:noreply, start_job(job, from, state)}
      {:error, changeset} -> {:reply, persist_error(changeset), state}
    end
  end

  defp accept_and_enqueue(job, from, state) do
    case Calculations.accept(job) do
      {:ok, _calculation} ->
        {:noreply, %{state | queue: :queue.in({job, from}, state.queue)}}

      {:error, changeset} ->
        {:reply, persist_error(changeset), state}
    end
  end

  defp persist_error(changeset) do
    {:error, "could not persist calculation: #{inspect(changeset.errors)}"}
  end

  defp start_job(job, from, state) do
    task = Task.Supervisor.async_nolink(Backend.TaskSupervisor, fn -> run(job) end)
    %{state | running: Map.put(state.running, task.ref, {from, job.id})}
  end

  defp run(job) do
    # The worker is a fresh Task process: re-attach the correlation ID and the
    # trace context of the frontend before any child span is started.
    Logger.metadata(correlation_id: job.id)

    attributes = %{
      "correlation.id" => job.id,
      "calc.operator" => job.operator
    }

    Telemetry.with_span_from(job.traceparent, "backend.calculate", attributes, fn span_ctx ->
      Logger.metadata(trace_id: Telemetry.trace_id(span_ctx))
      Logger.info("backend: calculation started")

      result = execute(job)
      Logger.info("backend: calculation finished: #{inspect(result)}")
      result
    end)
  end

  defp execute(job) do
    case Calculator.dispatch(job.operator, job.left, job.right) do
      {:ok, result} ->
        complete_and_publish(job, result)

      {:error, message} when is_binary(message) ->
        mark_failed(job.id, message)
        {:error, message}
    end
  end

  defp complete_and_publish(job, result) do
    case Calculations.complete(job.id, result) do
      {:ok, _calculation} ->
        case publish(job, result) do
          :ok ->
            {:ok, %{id: job.id, result: Integer.to_string(result)}}

          {:error, reason} ->
            message = "could not publish calculation: #{inspect(reason)}"
            mark_failed(job.id, message)
            {:error, message}
        end

      {:error, reason} ->
        message = "could not persist calculation: #{inspect(reason)}"
        mark_failed(job.id, message)
        {:error, message}
    end
  end

  # Only successful results reach the stream (SPECS FR-016).
  defp publish(job, result) do
    case Redis.publish(job, result) do
      {:ok, _entry_id} ->
        :ok

      {:error, reason} ->
        Logger.warning("could not publish #{job.id} to Redis: #{inspect(reason)}")
        {:error, reason}
    end
  end

  defp mark_failed(job_id, message) do
    case Calculations.fail(job_id, message) do
      {:ok, _calculation} ->
        :ok

      {:error, reason} ->
        Logger.error("could not mark #{job_id} as failed: #{inspect(reason)}")
    end
  end

  defp finish(ref, result, state) do
    {{from, _job_id}, running} = Map.pop(state.running, ref)
    GenServer.reply(from, result)
    start_next(%{state | running: running})
  end

  defp start_next(state) do
    case :queue.out(state.queue) do
      {{:value, {job, from}}, queue} -> start_job(job, from, %{state | queue: queue})
      {:empty, _queue} -> state
    end
  end
end
