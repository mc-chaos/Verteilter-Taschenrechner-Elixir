defmodule Frontend.EndpointOriginTest do
  use ExUnit.Case, async: false

  alias Frontend.Endpoint

  @ui_port 8120
  @configured_host "ui.example.test"

  setup do
    # The endpoint caches its configuration at boot. Simulate the runtime
    # configuration (PHX_HOST and the UI port) through the supported reload
    # path. The full cached config is passed so the reload does not drop
    # unrelated keys (signing salts, pubsub, ...); it is restored afterwards.
    original = endpoint_config()
    configured = Keyword.put(original, :url, host: @configured_host, port: @ui_port)

    Endpoint.config_change([{Endpoint, configured}], [])

    on_exit(fn ->
      Endpoint.config_change([{Endpoint, original}], [])
    end)
  end

  defp endpoint_config do
    :ets.tab2list(Endpoint)
    |> Enum.reject(&match?({:__config__, _}, &1))
  end

  defp origin(host, port, scheme \\ "http") do
    URI.parse("#{scheme}://#{host}:#{port}")
  end

  test "accepts the configured host on the UI port" do
    assert Endpoint.origin_allowed?(origin(@configured_host, @ui_port))
  end

  test "accepts localhost on the UI port" do
    assert Endpoint.origin_allowed?(origin("localhost", @ui_port))
  end

  test "accepts the numeric loopback address on the UI port" do
    assert Endpoint.origin_allowed?(origin("127.0.0.1", @ui_port))
  end

  test "rejects a foreign origin on the UI port" do
    refute Endpoint.origin_allowed?(origin("evil.example", @ui_port))
  end

  test "rejects loopback on a wrong port" do
    refute Endpoint.origin_allowed?(origin("127.0.0.1", 4000))
    refute Endpoint.origin_allowed?(origin("localhost", 4000))
  end

  test "rejects the configured host on a wrong port" do
    refute Endpoint.origin_allowed?(origin(@configured_host, 4000))
  end

  test "rejects a non-HTTP scheme" do
    refute Endpoint.origin_allowed?(origin("localhost", @ui_port, "ftp"))
  end
end
