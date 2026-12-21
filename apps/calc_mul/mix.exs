defmodule CalcMul.MixProject do
  use Mix.Project

  def project do
    [
      app: :calc_mul,
      version: "0.2.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      docs: [main: "CalcMul"]
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger],
      mod: {CalcMul.Application, []}
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:calc_proto, in_umbrella: true},
      {:grpc, "~> 1.1"},
      {:grpc_server, "~> 1.1"},
      {:protobuf, "~> 0.17.1"},
      {:stream_data, "~> 1.1", only: :test},
      {:opentelemetry_api, "~> 1.4"},
      {:opentelemetry, "~> 1.7"},
      {:opentelemetry_exporter, "~> 1.8"},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false}
      # {:dep_from_hexpm, "~> 0.3.0"},
      # {:dep_from_git, git: "https://github.com/elixir-lang/my_dep.git", tag: "0.1.0"},
      # {:sibling_app_in_umbrella, in_umbrella: true}
    ]
  end
end
