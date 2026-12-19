defmodule Backend.Server do
  @moduledoc """
  Entry point for calculation jobs and the bounded worker pool.

  The pool runs at most `max_workers` jobs at the same time (16 by default,
  configurable with `BACKEND_MAX_WORKERS` or the `:max_workers` application
  environment) and keeps up to `max_pending` jobs waiting (128 by default,
  configurable with `BACKEND_MAX_PENDING` or `:max_pending`); a job beyond
  that is rejected instead of growing the queue without bound.

  Flow of one accepted job:

    1. `Backend.Validation` checks the input. Invalid input is answered with
       `{:error, message}` (the documented 400 path) and creates no job.
    2. A UUIDv4 correlation ID is generated and the row is inserted with
       status `"pending"` (`Backend.Calculations.accept/1`).
    3. A worker calls `Backend.Calculator` (the matching `calc_*` app),
       marks the row `"completed"` with the result and only then publishes
       it with `Backend.Redis`. A failure marks the row `"failed"` with the
       error message; nothing is published to the stream.

  A database outage does not crash the server: the database calls are
  guarded, the error is logged with the correlation ID, and the caller gets
  `{:error, "backend unreachable: database unavailable"}`. The supervision
  tree stays up, so no restart storm follows.
  """
  use GenServer
  require Logger

  alias Backend.{Calculations, Calculator, Job, Metrics, Redis, Telemetry, Validation}

  @default_max_workers 16
  @default_max_pending 128
  @busy_message "backend is busy, try again later"
  @db_unavailable "backend unreachable: database unavailable"
  @call_timeout 5_000
  @db_retry_window 1_000
  @db_retry_interval 50

  @doc """
  Submits a calculation.

  Returns `{:ok, %{id: correlation_id, result: result}}` or
  `{:error, message}` for invalid input or a full backend.

  `traceparent` is the optional W3C trace context of the caller (a carrier
  as produced by `Backend.Telemetry.inject/0`). It is carried into the
  worker process so the backend and the `calc_*` app continue the trace.

  `actor` is the authenticated caller (`%{subject: ..., roles: [...]}`, from
  the verified frontend session) or `nil` for an internal caller. Its subject
  becomes the `user_id` of the stored row.
  """
  @spec calculate(term(), term(), term(), map() | nil, Backend.Job.traceparent()) ::
          {:ok, %{id: String.t(), result: String.t()}} | {:error, String.t()}
  def calculate(left, right, operator, actor \\ nil, traceparent \\ nil) do
    GenServer.call(
      __MODULE__,
      {:calculate, left, right, operator, actor, traceparent},
      @call_timeout
    )
  end

  @doc false
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc false
  @impl true
  def init(_opts) do
    {:ok,
     %{
       running: %{},
       queue: :queue.new(),
       max_workers: positive_integer(:max_workers, "BACKEND_MAX_WORKERS", @default_max_workers),
       max_pending: positive_integer(:max_pending, "BACKEND_MAX_PENDING", @default_max_pending)
     }}
  end

  @doc false
  @impl true
  def handle_call({:calculate, left, right, operator, traceparent}, from, state) do
    # Legacy message shape without an actor (internal callers and older tests).
    handle_call({:calculate, left, right, operator, nil, traceparent}, from, state)
  end

  def handle_call({:calculate, left, right, operator, actor, traceparent}, from, state) do
    case Validation.validate(left, right, operator) do
      {:ok, {left, right, operator}} ->
        job = %Job{
          id: Ecto.UUID.generate(),
          left: left,
          right: right,
          operator: operator,
          traceparent: traceparent,
          user_id: user_id(actor)
        }

        cond do
          map_size(state.running) < state.max_workers ->
            accept_and_start(job, from, state)

          :queue.len(state.queue) < state.max_pending ->
            accept_and_enqueue(job, from, state)

          true ->
            Metrics.record_error(:backend_busy)
            {:reply, {:error, @busy_message}, state}
        end

      {:error, message} ->
        Metrics.record_error(:invalid_input)
        {:reply, {:error, message}, state}
    end
  end

  @doc false
  @impl true
  def handle_info({ref, result}, state) when is_reference(ref) do
    Process.demonitor(ref, [:flush])
    {:noreply, finish(ref, result, state)}
  end

  def handle_info({:DOWN, ref, :process, _pid, reason}, state) do
    case Map.fetch(state.running, ref) do
      {:ok, {_from, job_id, _operator}} ->
        Logger.error("calculation worker crashed: #{inspect(reason)}")
        Metrics.record_error(:worker_crashed)
        mark_failed(job_id, "calculation failed")
        {:noreply, finish(ref, {:error, "calculation failed"}, state)}

      :error ->
        {:noreply, state}
    end
  end

  # The row is written only for a job that is really accepted, so a rejected
  # request never leaves a pending row behind.
  defp accept_and_start(job, from, state) do
    case accept(job) do
      {:ok, _calculation} ->
        {:noreply, start_job(job, from, state)}

      {:db_error, message} ->
        Metrics.record_error(:database_unavailable)
        {:reply, {:error, message}, state}

      {:error, changeset} ->
        Metrics.record_error(:persist_failed)
        {:reply, persist_error(changeset), state}
    end
  end

  defp accept_and_enqueue(job, from, state) do
    case accept(job) do
      {:ok, _calculation} ->
        {:noreply, %{state | queue: :queue.in({job, from}, state.queue)}}

      {:db_error, message} ->
        Metrics.record_error(:database_unavailable)
        {:reply, {:error, message}, state}

      {:error, changeset} ->
        Metrics.record_error(:persist_failed)
        {:reply, persist_error(changeset), state}
    end
  end

  defp accept(job) do
    safe_db("persist calculation #{job.id}", fn -> Calculations.accept(job) end)
  end

  defp persist_error(changeset) do
    {:error, "could not persist calculation: #{inspect(changeset.errors)}"}
  end

  defp start_job(job, from, state) do
    task = Task.Supervisor.async_nolink(Backend.TaskSupervisor, fn -> run(job) end)

    %{
      state
      | running: Map.put(state.running, task.ref, {from, job.id, job.operator})
    }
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

      started = System.monotonic_time()
      result = execute(job)
      Metrics.record_duration(duration_ms(started))
      Logger.info("backend: calculation finished: #{inspect(result)}")
      result
    end)
  end

  defp duration_ms(started) do
    System.monotonic_time()
    |> Kernel.-(started)
    |> System.convert_time_unit(:native, :millisecond)
  end

  defp execute(job) do
    case Calculator.dispatch(job.operator, job.left, job.right) do
      {:ok, result} ->
        complete_and_publish(job, result)

      {:error, message} when is_binary(message) ->
        Metrics.record_error(:calculation_failed)
        mark_failed(job.id, message)
        {:error, message}
    end
  end

  defp complete_and_publish(job, result) do
    case safe_db("complete calculation #{job.id}", fn -> Calculations.complete(job.id, result) end) do
      {:ok, _calculation} ->
        case publish(job, result) do
          :ok ->
            {:ok, %{id: job.id, result: Integer.to_string(result)}}

          {:error, reason} ->
            message = "could not publish calculation: #{inspect(reason)}"
            Metrics.record_error(:publish_failed)
            mark_failed(job.id, message)
            {:error, message}
        end

      {:db_error, message} ->
        Metrics.record_error(:database_unavailable)
        mark_failed(job.id, message)
        {:error, message}

      {:error, reason} ->
        message = "could not persist calculation: #{inspect(reason)}"
        Metrics.record_error(:persist_failed)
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
    case safe_db("mark #{job_id} as failed", fn -> Calculations.fail(job_id, message) end) do
      {:ok, _calculation} ->
        :ok

      {:db_error, _message} ->
        :ok

      {:error, reason} ->
        Logger.error("could not mark #{job_id} as failed: #{inspect(reason)}")
    end
  end

  # Database calls in the server and worker processes must never take the
  # supervision tree down. A connection error, a driver error, an exception
  # from a missing Repo or a connection exit becomes a logged
  # `{:db_error, message}` tuple instead; the caller is answered with the
  # documented `{:error, message}` contract.
  defp safe_db(context, fun) do
    deadline = System.monotonic_time(:millisecond) + @db_retry_window
    safe_db_attempt(context, fun, deadline)
  end

  defp safe_db_attempt(context, fun, deadline) do
    try do
      fun.()
    rescue
      error in [DBConnection.ConnectionError, Postgrex.Error, RuntimeError] ->
        handle_db_error(context, fun, deadline, error)

      error ->
        reraise error, __STACKTRACE__
    catch
      :exit, reason ->
        handle_db_exit(context, fun, deadline, reason)
    end
  end

  defp handle_db_error(context, fun, deadline, error) do
    if retryable_error?(error) do
      retry_db(context, fun, deadline, Exception.message(error))
    else
      db_failure(context, Exception.message(error))
    end
  end

  defp handle_db_exit(context, fun, deadline, reason) do
    if retryable_exit?(reason) do
      retry_db(context, fun, deadline, inspect(reason))
    else
      db_failure(context, inspect(reason))
    end
  end

  # A pool that was just (re)started has no connection yet and drops the
  # first checkout. That is transient: a short retry rides out the pool
  # startup instead of reporting an outage that is already over.
  defp retryable_error?(%DBConnection.ConnectionError{message: message}) do
    String.contains?(message, ["connection not available", "request was dropped"])
  end

  defp retryable_error?(_error), do: false

  defp retryable_exit?({_, {DBConnection.Holder, :checkout, _}}), do: true
  defp retryable_exit?(_reason), do: false

  defp retry_db(context, fun, deadline, reason) do
    if System.monotonic_time(:millisecond) < deadline do
      Process.sleep(@db_retry_interval)
      safe_db_attempt(context, fun, deadline)
    else
      db_failure(context, reason)
    end
  end

  defp db_failure(context, reason) do
    Logger.error("backend: #{context} failed, database unavailable: #{reason}")
    {:db_error, @db_unavailable}
  end

  defp finish(ref, result, state) do
    {{from, _job_id, operator}, running} = Map.pop(state.running, ref)
    Metrics.record_calculation(operator, result_status(result))
    GenServer.reply(from, result)
    start_next(%{state | running: running})
  end

  defp result_status({:ok, _result}), do: :completed
  defp result_status({:error, _message}), do: :failed

  defp user_id(%{subject: subject}) when is_binary(subject), do: subject
  defp user_id(_actor), do: nil

  defp start_next(state) do
    case :queue.out(state.queue) do
      {{:value, {job, from}}, queue} -> start_job(job, from, %{state | queue: queue})
      {:empty, _queue} -> state
    end
  end

  # Application environment first, then the environment variable, then the
  # default. A non-positive or unparsable value falls back to the default.
  defp positive_integer(app_key, env_var, default) do
    value =
      Application.get_env(:backend, app_key) ||
        System.get_env(env_var) ||
        default

    case value do
      number when is_integer(number) and number > 0 ->
        number

      text when is_binary(text) ->
        case Integer.parse(text) do
          {number, ""} when number > 0 -> number
          _ -> default
        end

      _ ->
        default
    end
  end
end
