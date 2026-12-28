defmodule Frontend.MixProject do
  use Mix.Project

  @version "0.2.0"

  def project do
    [
      app: :frontend,
      version: @version,
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      build_embedded: Mix.env() == :prod,
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [
      extra_applications: [:logger, :crypto, :inets, :ssl],
      mod: {Frontend.Application, []}
    ]
  end

  defp deps do
    [
      {:calc_proto, in_umbrella: true},
      {:phoenix, "~> 1.8"},
      {:phoenix_live_view, "~> 1.2"},
      {:phoenix_html, "~> 4.4"},
      {:plug_cowboy, "~> 2.9"},
      {:jason, "~> 1.4"},
      {:gettext, "~> 1.1"},
      {:grpc, "~> 1.2"},
      {:opentelemetry, "~> 1.7"},
      {:opentelemetry_api, "~> 1.5"},
      {:opentelemetry_exporter, "~> 1.11"},
      {:opentelemetry_phoenix, "~> 2.0"},
      {:lazy_html, ">= 0.1.0", only: :test}
    ]
  end
end
