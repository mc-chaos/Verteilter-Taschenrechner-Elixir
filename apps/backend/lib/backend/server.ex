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
    2. A UUIDv4 correlation ID is generated.
    3. A worker calls `Backend.Calculator` (the matching `calc_*` app),
       persists the row with `Backend.Calculations` and only then publishes
       it with `Backend.Redis`.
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

        {:noreply, schedule(job, from, state)}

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
    if Map.has_key?(state.running, ref) do
      Logger.error("calculation worker crashed: #{inspect(reason)}")
      {:noreply, finish(ref, {:error, "calculation failed"}, state)}
    else
      {:noreply, state}
    end
  end

  defp schedule(job, from, %{running: running} = state)
       when map_size(running) < @max_workers do
    start_job(job, from, state)
  end

  defp schedule(job, from, %{queue: queue} = state) do
    if :queue.len(queue) >= @max_pending do
      GenServer.reply(from, {:error, "backend is busy, try again later"})
      state
    else
      %{state | queue: :queue.in({job, from}, queue)}
    end
  end

  defp start_job(job, from, state) do
    task = Task.Supervisor.async_nolink(Backend.TaskSupervisor, fn -> run(job) end)
    %{state | running: Map.put(state.running, task.ref, from)}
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
    with {:ok, result} <- Calculator.dispatch(job.operator, job.left, job.right),
         {:ok, _calculation} <- Calculations.persist(job, result) do
      publish(job, result)
      {:ok, %{id: job.id, result: Integer.to_string(result)}}
    else
      {:error, %Ecto.Changeset{} = changeset} ->
        {:error, "could not persist calculation: #{inspect(changeset.errors)}"}

      {:error, message} when is_binary(message) ->
        {:error, message}
    end
  end

  defp publish(job, result) do
    case Redis.publish(job, result) do
      {:ok, _entry_id} ->
        :ok

      {:error, reason} ->
        Logger.warning("could not publish #{job.id} to Redis: #{inspect(reason)}")
    end
  end

  defp finish(ref, result, state) do
    {from, running} = Map.pop(state.running, ref)
    if from, do: GenServer.reply(from, result)
    start_next(%{state | running: running})
  end

  defp start_next(state) do
    case :queue.out(state.queue) do
      {{:value, {job, from}}, queue} -> start_job(job, from, %{state | queue: queue})
      {:empty, _queue} -> state
    end
  end
end
