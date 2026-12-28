defmodule Backend.Server do
  @moduledoc """
  GenServer that accepts, validates and processes calculations.

  It runs at most `BACKEND_MAX_WORKERS` jobs (default 16) at the same time
  and keeps up to `BACKEND_MAX_PENDING` jobs waiting (default 128). A job
  beyond that is rejected with `"backend is busy, try again later"` and
  leaves no row in the database.

  An accepted job inserts a pending row, is dispatched to the operator's
  `calc_*` service through `Backend.TaskSupervisor`, and persists the
  completed result or error before publishing a completed result to Redis.
  """

  use GenServer
  require Logger

  alias Backend.{Calculations, Job, Redis, Telemetry, Validation}

  @default_max_workers 16
  @default_max_pending 128

  @type result :: {:ok, %{id: String.t(), result: String.t()}} | {:error, String.t()}

  def start_link(opts \\ []) do
    {name, opts} = Keyword.pop(opts, :name, __MODULE__)
    GenServer.start_link(__MODULE__, opts, name: name)
  end

  @doc """
  Accepts and processes a calculation synchronously.

  Accepts `(left, right, operator, opts)`, `(left, right, operator)`,
  `(id, left, right, operator, opts)` or a `Backend.Job`. Options may carry
  `:id`, `:user_id` and `:traceparent`. Arguments are never reordered by
  guessing operator positions; malformed input is rejected by validation.
  """
  @spec calculate(term(), term(), term(), keyword() | term()) :: result()
  def calculate(left, right, operator, opts) when is_list(opts) do
    call_server(left, right, operator, opts)
  end

  def calculate(left, right, operator, extra) do
    call_server(left, right, operator, extra_options(extra))
  end

  @spec calculate(term(), term(), term()) :: result()
  def calculate(left, right, operator) do
    call_server(left, right, operator, [])
  end

  @spec calculate(term(), term(), term(), term(), keyword() | term()) :: result()
  def calculate(id, left, right, operator, opts) when is_list(opts) do
    call_server(left, right, operator, Keyword.put_new(opts, :id, id))
  end

  def calculate(id, left, right, operator, extra) do
    call_server(
      left,
      right,
      operator,
      Keyword.put_new(extra_options(extra), :id, id)
    )
  end

  @spec calculate(Job.t(), keyword()) :: result()
  def calculate(%Job{} = job, opts \\ []) do
    opts =
      opts
      |> Keyword.put_new(:id, job.id)
      |> Keyword.put_new(:user_id, job.user_id)
      |> Keyword.put_new(:traceparent, job.traceparent)

    call_server(job.left, job.right, job.operator, opts)
  end

  defp call_server(left, right, operator, opts) when is_list(opts) do
    params = %{
      id: opts[:id],
      left: left,
      right: right,
      operator: operator,
      user_id: opts[:user_id],
      traceparent: opts[:traceparent]
    }

    GenServer.call(server(opts), {:calculate, params}, :infinity)
  end

  defp extra_options(nil), do: []

  defp extra_options(extra) when is_binary(extra) do
    if Regex.match?(~r/\A[0-9a-f]{2}-[0-9a-f]{32}-[0-9a-f]{16}-[0-9a-f]{2}\z/, extra) do
      [traceparent: extra]
    else
      [user_id: extra]
    end
  end

  defp extra_options(_extra), do: []

  @impl true
  def init(opts) do
    state = %{
      max_workers:
        Keyword.get(opts, :max_workers) || env_int("BACKEND_MAX_WORKERS", @default_max_workers),
      max_pending:
        Keyword.get(opts, :max_pending) || env_int("BACKEND_MAX_PENDING", @default_max_pending),
      running: %{},
      queue: :queue.new()
    }

    {:ok, state}
  end

  @impl true
  def handle_call({:calculate, params}, from, state) do
    left = normalize_operand(params[:left])
    right = normalize_operand(params[:right])

    case Validation.validate(left, right, params[:operator]) do
      {:error, message} ->
        {:reply, {:error, message}, state}

      {:ok, {left, right}} ->
        job = build_job(params, left, right)

        cond do
          map_size(state.running) < state.max_workers ->
            accept_and_start(job, from, state)

          :queue.len(state.queue) < state.max_pending ->
            accept_and_enqueue(job, from, state)

          true ->
            {:reply, {:error, "backend is busy, try again later"}, state}
        end
    end
  end

  @impl true
  def handle_info({ref, result}, state) when is_reference(ref) do
    case Map.pop(state.running, ref) do
      {nil, _running} ->
        {:noreply, state}

      {%{from: from}, running} ->
        GenServer.reply(from, result)
        {:noreply, dispatch_next(%{state | running: running})}
    end
  end

  def handle_info({:DOWN, ref, :process, _pid, reason}, state) when is_reference(ref) do
    case Map.pop(state.running, ref) do
      {nil, _running} ->
        {:noreply, state}

      {%{from: from, job: job}, running} ->
        log_failure("worker exited", job, format_reason(reason))
        message = "could not calculate"
        safe_fail(job.id, message)
        GenServer.reply(from, {:error, message})
        {:noreply, dispatch_next(%{state | running: running})}
    end
  end

  def handle_info(_message, state), do: {:noreply, state}

  defp accept_and_start(job, from, state) do
    case accept_job(job) do
      {:ok, _row} ->
        {:noreply, start_job(job, from, state)}

      {:error, reason} ->
        {:reply, {:error, persist_error(job, reason)}, state}
    end
  end

  defp accept_and_enqueue(job, from, state) do
    case accept_job(job) do
      {:ok, _row} ->
        {:noreply, %{state | queue: :queue.in({from, job}, state.queue)}}

      {:error, reason} ->
        {:reply, {:error, persist_error(job, reason)}, state}
    end
  end

  defp start_job(job, from, state) do
    task =
      Task.Supervisor.async_nolink(Backend.TaskSupervisor, fn ->
        run_job_guarded(job)
      end)

    %{state | running: Map.put(state.running, task.ref, %{from: from, job: job})}
  end

  defp dispatch_next(state) do
    case :queue.out(state.queue) do
      {{:value, {from, job}}, rest} ->
        start_job(job, from, %{state | queue: rest})

      {:empty, _queue} ->
        state
    end
  end

  defp run_job_guarded(job) do
    try do
      run_job(job)
    rescue
      error ->
        log_failure("calculate crashed", job, Exception.message(error))
        message = "could not calculate"
        safe_fail(job.id, message)
        {:error, message}
    catch
      kind, reason ->
        log_failure("calculate crashed", job, inspect({kind, reason}))
        message = "could not calculate"
        safe_fail(job.id, message)
        {:error, message}
    end
  end

  defp run_job(job) do
    Telemetry.put_logger_metadata(job.id, job.traceparent)

    case Backend.Calculator.dispatch(job.operator, job.left, job.right,
           id: job.id,
           traceparent: job.traceparent
         ) do
      {:ok, result} ->
        result = to_text(result)

        case Calculations.complete(job.id, result) do
          {:ok, _row} ->
            publish_result(job, result)
            {:ok, %{id: job.id, result: result}}

          {:error, reason} ->
            log_failure("persist calculation", job, format_reason(reason))
            {:error, "could not persist calculation"}
        end

      {:error, message} ->
        message = to_text(message)
        safe_fail(job.id, message)
        {:error, message}
    end
  end

  defp publish_result(job, result) do
    entry = %{
      id: job.id,
      left_operand: to_text(job.left),
      right_operand: to_text(job.right),
      operator: job.operator
    }

    case Redis.publish(entry, result) do
      {:ok, _id} ->
        :ok

      {:error, reason} ->
        Logger.warning("Redis publish failed for #{job.id}: #{inspect(reason)}")
        :ok
    end
  end

  defp safe_fail(id, message) do
    case Calculations.fail(id, message) do
      {:ok, _row} ->
        :ok

      {:error, reason} ->
        Logger.warning("Could not mark calculation #{id} as failed: #{inspect(reason)}")
        :error
    end
  rescue
    error ->
      Logger.warning("Could not mark calculation #{id} as failed: #{Exception.message(error)}")
      :error
  catch
    kind, reason ->
      Logger.warning("Could not mark calculation #{id} as failed: #{inspect({kind, reason})}")
      :error
  end

  defp accept_job(job) do
    case Calculations.accept(job) do
      {:ok, row} -> {:ok, row}
      {:error, reason} -> {:error, reason}
    end
  rescue
    error -> {:error, error}
  catch
    kind, reason -> {:error, {kind, reason}}
  end

  defp build_job(params, left, right) do
    %Job{
      id: normalize_id(params[:id]),
      left: left,
      right: right,
      operator: params[:operator],
      traceparent: presence(params[:traceparent]),
      user_id: preserve(params[:user_id])
    }
  end

  defp normalize_id(id) when is_binary(id) and id != "", do: id
  defp normalize_id(_), do: Ecto.UUID.generate()

  defp preserve(nil), do: "anonymous"
  defp preserve(""), do: "anonymous"
  defp preserve(value) when is_binary(value), do: value
  defp preserve(_value), do: "anonymous"

  defp presence(nil), do: nil
  defp presence(""), do: nil
  defp presence(value), do: value

  defp normalize_operand(value) when is_integer(value), do: Integer.to_string(value)
  defp normalize_operand(value), do: value

  defp persist_error(job, reason) do
    log_failure("persist calculation", job, format_reason(reason))
    "could not persist calculation"
  end

  defp log_failure(message, job, detail) do
    Logger.error(
      "Backend #{message} failed: #{detail}",
      correlation_id: job.id,
      trace_id: Telemetry.trace_id(job.traceparent)
    )
  end

  defp format_reason(%Ecto.Changeset{} = changeset) do
    changeset
    |> Ecto.Changeset.traverse_errors(fn {message, opts} ->
      Enum.reduce(opts, message, fn {key, value}, acc ->
        String.replace(acc, "%{#{key}}", to_string(value))
      end)
    end)
    |> inspect()
  end

  defp format_reason(reason) when is_binary(reason), do: reason
  defp format_reason(%{__exception__: true} = error), do: Exception.message(error)
  defp format_reason(reason), do: inspect(reason)

  defp to_text(nil), do: ""
  defp to_text(value) when is_binary(value), do: value
  defp to_text(value) when is_integer(value), do: Integer.to_string(value)
  defp to_text(value), do: to_string(value)

  defp server(opts) do
    Keyword.get(opts, :server, __MODULE__)
  end

  defp env_int(name, default) do
    case System.get_env(name) do
      nil ->
        default

      "" ->
        default

      value ->
        case Integer.parse(value) do
          {integer, ""} when integer > 0 -> integer
          _ -> default
        end
    end
  end
end
