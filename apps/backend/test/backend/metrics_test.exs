defmodule Backend.MetricsTest do
  @moduledoc """
  The metric counters move for one valid and one invalid request.

  The OTel SDK in this project (`opentelemetry_experimental` 0.6) ships
  `:otel_metric_exporter_pid`, an in-memory exporter that sends every
  collected metric to a process as `{:otel_metric, metric}`. The test swaps
  the backend meter provider for one whose reader uses that exporter,
  recreates the production instruments with `Backend.Metrics.setup/0`, drives
  the requests through `Backend.Server`, forces one synchronous collection
  with `:otel_meter_provider.force_flush/1` and asserts on the exported
  datapoints. The original provider is restored in `on_exit`.
  """

  use ExUnit.Case, async: false

  alias Backend.{Metrics, RedisConnection, Repo, Server}

  @migrations Path.expand("../../priv/repo/migrations", __DIR__)

  setup do
    if Process.whereis(Repo) == nil do
      start_supervised!(Repo)
    end

    Ecto.Migrator.run(Repo, @migrations, :up, all: true, log: false)
    Ecto.Adapters.SQL.query!(Repo, "TRUNCATE TABLE calculations", [])

    if Process.whereis(RedisConnection) == nil do
      start_supervised!({Redix, name: RedisConnection, host: "localhost", port: 6379})
    end

    swap_in_test_provider()

    :ok
  end

  test "the counters increase for one valid and one invalid request" do
    actor = %{subject: "test-user", roles: []}
    assert {:ok, %{result: "3"}} = Server.calculate(1, 2, "+", actor)
    assert {:error, _message} = Server.calculate("not a number", 2, "+", actor)

    :otel_meter_provider.force_flush(:backend_metrics)

    accepted = collect_metric(:"backend.calculation.accepted")
    assert datapoint_value(accepted, %{"operator" => "+", "status" => "completed"}) == 1

    errors = collect_metric(:"backend.calculation.errors")
    assert datapoint_value(errors, %{"reason" => "invalid_input"}) == 1
  end

  # Attaches a reader with the in-memory exporter to the backend meter
  # provider. The provider itself is replaced so no reader of the production
  # OTLP configuration has to be removed from a running server.
  defp swap_in_test_provider do
    original = backend_provider_sup()

    if original != nil do
      :supervisor.terminate_child(:otel_meter_provider_sup, original)
    end

    start_test_provider()
    Metrics.setup()

    on_exit(fn ->
      case backend_provider_sup() do
        nil -> :ok
        pid -> :supervisor.terminate_child(:otel_meter_provider_sup, pid)
      end

      Metrics.start_provider()
      Metrics.setup()
    end)
  end

  defp start_test_provider do
    config = %{
      readers: [
        %{
          module: :otel_metric_reader,
          config: %{exporter: {:otel_metric_exporter_pid, self()}}
        }
      ]
    }

    {:ok, _pid} =
      :otel_meter_provider_sup.start(
        :backend_metrics,
        :otel_resource_detector.get_resource(),
        config
      )
  end

  # The meter provider for `Backend.Metrics` is the one whose meter server is
  # registered as `otel_meter_provider_backend_metrics`.
  defp backend_provider_sup do
    Enum.find_value(Supervisor.which_children(:otel_meter_provider_sup), fn
      {_id, sup, _type, _modules} ->
        case List.keyfind(Supervisor.which_children(sup), :otel_meter_server, 0) do
          {_, server, _, _} ->
            case Process.info(server, :registered_name) do
              {:registered_name, :otel_meter_provider_backend_metrics} -> sup
              _ -> nil
            end

          nil ->
            nil
        end
    end)
  end

  defp collect_metric(name) do
    assert_receive {:otel_metric, {:metric, ^name, _scope, _description, _unit, data}}, 2_000
    data
  end

  defp datapoint_value({:sum, datapoints, _temporality, _monotonic}, expected) do
    Enum.find_value(datapoints, fn
      {:datapoint, attributes, _start, _time, value, _exemplars, _flags} ->
        if matches?(attributes, expected), do: value, else: nil
    end)
  end

  defp matches?(attributes, expected) do
    Enum.all?(expected, fn {key, wanted} -> attribute(attributes, key) == wanted end)
  end

  defp attribute(attributes, key) do
    Map.get(attributes, key) || Map.get(attributes, String.to_atom(key))
  end
end
