defmodule Frontend.Telemetry do
  @moduledoc """
  Best-effort OpenTelemetry setup for the frontend.

  The runtime configuration (`config :opentelemetry`, OTLP/gRPC, batch) is
  provided by `config/runtime.exs`; this module copies the OTLP endpoint and
  protocol to `:opentelemetry_exporter` when needed and attaches the Phoenix
  instrumentation handlers. Failures are logged and never prevent boot.
  """

  require Logger

  @doc "Sets up OTel exporter options and Phoenix instrumentation."
  @spec setup() :: :ok
  def setup do
    configure_exporter()
    setup_phoenix()
    :ok
  end

  defp configure_exporter do
    otel =
      case Application.get_all_env(:opentelemetry) do
        list when is_list(list) -> list
        _ -> []
      end

    copy_env(otel, :otlp_endpoint)
    copy_env(otel, :otlp_protocol)
    copy_env(otel, :otlp_headers)
    copy_env(otel, :otlp_compression)
  end

  defp copy_env(otel, key) do
    case Keyword.get(otel, key) do
      nil -> :ok
      value -> Application.put_env(:opentelemetry_exporter, key, value)
    end
  end

  defp setup_phoenix do
    if Code.ensure_loaded?(OpentelemetryPhoenix) and
         function_exported?(OpentelemetryPhoenix, :setup, 1) do
      try do
        OpentelemetryPhoenix.setup(adapter: :cowboy2)
      rescue
        error ->
          Logger.warning(
            "OpenTelemetry Phoenix instrumentation not set up: #{Exception.message(error)}"
          )

          :ok
      catch
        kind, reason ->
          Logger.warning(
            "OpenTelemetry Phoenix instrumentation not set up: #{inspect({kind, reason})}"
          )

          :ok
      end
    else
      :ok
    end
  end
end
