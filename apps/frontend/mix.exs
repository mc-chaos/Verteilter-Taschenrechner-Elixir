defmodule Frontend.MixProject do
  use Mix.Project

  def project do
    [
      app: :frontend,
      version: "0.2.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      docs: [main: "Frontend"]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger, :inets, :ssl],
      mod: {Frontend.Application, []}
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:gettext, "~> 1.1"},
      {:phoenix, "~> 1.8"},
      {:phoenix_live_view, "~> 1.2"},
      {:phoenix_html, "~> 4.4"},
      {:plug_cowboy, "~> 2.9"},
      {:jason, "~> 1.4"},
      {:openid_connect, "~> 1.0"},
      {:opentelemetry_api, "~> 1.4"},
      {:opentelemetry, "~> 1.7"},
      {:opentelemetry_exporter, "~> 1.8"},
      {:opentelemetry_phoenix, "~> 2.0"},
      {:calc_proto, in_umbrella: true},
      {:grpc, "~> 1.1"},
      {:lazy_html, "~> 0.1", only: :test},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false}
    ]
  end
end
