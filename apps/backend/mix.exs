defmodule Backend.MixProject do
  use Mix.Project

  def project do
    [
      app: :backend,
      version: "0.2.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      docs: [main: "Backend"]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger],
      mod: {Backend.Application, []}
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:ecto_sql, "~> 3.15"},
      {:postgrex, "~> 0.23.1"},
      {:redix, "~> 1.10"},
      {:jason, "~> 1.4"},
      {:opentelemetry_api, "~> 1.4"},
      {:opentelemetry, "~> 1.7"},
      {:opentelemetry_experimental, "~> 0.6"},
      {:opentelemetry_exporter, "~> 1.8"},
      {:opentelemetry_ecto, "~> 1.2"},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:calc_proto, in_umbrella: true},
      {:grpc, "~> 1.1"},
      {:grpc_server, "~> 1.1"},
      {:mint, "~> 1.9"},
      {:calc_add, in_umbrella: true},
      {:calc_sub, in_umbrella: true},
      {:calc_mul, in_umbrella: true},
      {:calc_div, in_umbrella: true}
    ]
  end
end
