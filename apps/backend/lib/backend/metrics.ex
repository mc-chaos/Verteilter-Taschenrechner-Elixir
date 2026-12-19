defmodule Backend.Metrics do
  @moduledoc """
  OpenTelemetry metrics for the calculation path.

  Three instruments describe the backend's work:

    * `backend.calculation.accepted` (counter, attributes `operator` and
      `status`) counts accepted jobs by their final status
      (`completed` or `failed`),
    * `backend.calculation.errors` (counter, attribute `reason`) counts
      rejected or failed work by a low-cardinality reason,
    * `backend.calculation.duration` (histogram, milliseconds) records how
      long the calculator dispatch and persistence of one job took.

  The meter is registered in `Backend.Application.start/2`. The SDK is the
  `opentelemetry_experimental` metrics implementation; it exports over OTLP
  to the collector. Only low-cardinality attributes are used: the
  correlation ID and the trace ID are never metric dimensions.
  """

  require Logger

  @meter_name :backend_metrics
  @instruments_key {__MODULE__, :instruments}
  @accepted :"backend.calculation.accepted"
  @errors :"backend.calculation.errors"
  @duration :"backend.calculation.duration"
  @default_export_interval_ms 5_000

  @doc """
  Starts the metrics provider and creates the instruments.

  Failures are logged and swallowed: metrics must never stop a calculation.
  """
  @spec setup() :: :ok
  def setup do
    meter =
      :otel_meter_provider.get_meter(
        @meter_name,
        :opentelemetry.instrumentation_scope("backend", "0.2.0", "")
      )

    instruments = %{
      accepted:
        :otel_meter.create_counter(meter, @accepted, counter_opts("Accepted calculations")),
      errors: :otel_meter.create_counter(meter, @errors, counter_opts("Failed calculations")),
      duration:
        :otel_meter.create_histogram(meter, @duration, %{
          description: "Calculation duration",
          unit: "ms"
        })
    }

    :persistent_term.put(@instruments_key, {meter, instruments})
    :ok
  rescue
    error ->
      Logger.warning("metrics setup failed: #{Exception.message(error)}")
      :ok
  end

  @doc """
  Starts the meter provider with an OTLP reader.

  Called from `Backend.Application.start/2` before `setup/0`. The endpoint is
  the same one the trace exporter uses.
  """
  @spec start_provider() :: :ok
  def start_provider do
    config = %{readers: [reader()]}

    case :otel_meter_provider_sup.start(@meter_name, resource(), config) do
      {:ok, _pid} -> :ok
      {:error, {:already_started, _pid}} -> :ok
      {:error, :already_present} -> :ok
      {:error, reason} -> Logger.warning("metrics provider not started: #{inspect(reason)}")
    end

    :ok
  rescue
    error ->
      Logger.warning("metrics provider not started: #{Exception.message(error)}")
      :ok
  end

  @doc """
  Counts one accepted calculation by operator and final status.
  """
  @spec record_calculation(term(), atom()) :: :ok
  def record_calculation(operator, status) do
    record(@accepted, %{
      "operator" => to_string(operator),
      "status" => to_string(status)
    })
  end

  @doc """
  Counts one error by reason.
  """
  @spec record_error(atom()) :: :ok
  def record_error(reason) do
    record(@errors, %{"reason" => to_string(reason)})
  end

  @doc """
  Records the duration of one calculation in milliseconds.
  """
  @spec record_duration(non_neg_integer()) :: :ok
  def record_duration(milliseconds) when is_integer(milliseconds) and milliseconds >= 0 do
    case :persistent_term.get(@instruments_key, nil) do
      {meter, %{duration: _instrument}} ->
        safe(fn ->
          :otel_histogram.record(:otel_ctx.get_current(), meter, @duration, milliseconds, %{})
        end)

      nil ->
        :ok
    end
  end

  defp record(name, attributes) do
    case :persistent_term.get(@instruments_key, nil) do
      {meter, instruments} when is_map_key(instruments, :accepted) ->
        safe(fn ->
          :otel_counter.add(:otel_ctx.get_current(), meter, name, 1, attributes)
        end)

      nil ->
        :ok
    end
  end

  defp safe(fun) do
    try do
      fun.()
    catch
      _kind, _reason -> :ok
    end

    :ok
  end

  defp reader do
    %{
      module: :otel_metric_reader,
      config: %{
        export_interval_ms: export_interval_ms(),
        exporter: {:otel_exporter_metrics_otlp, exporter_config()}
      }
    }
  end

  defp exporter_config do
    %{
      endpoints: [otlp_endpoint()],
      protocol: :grpc
    }
  end

  defp otlp_endpoint do
    Application.get_env(:opentelemetry_exporter, :otlp_endpoint, "http://localhost:4317")
  end

  defp export_interval_ms do
    case System.get_env("OTEL_METRIC_EXPORT_INTERVAL") do
      nil ->
        @default_export_interval_ms

      value ->
        case Integer.parse(value) do
          {interval, ""} when interval > 0 -> interval
          _ -> @default_export_interval_ms
        end
    end
  end

  defp resource do
    :otel_resource_detector.get_resource()
  end

  defp counter_opts(description) do
    %{description: description, unit: "{calculation}"}
  end
end
