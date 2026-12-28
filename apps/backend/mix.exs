defmodule Backend.MixProject do
  use Mix.Project

  @version "0.2.0"

  def project do
    [
      app: :backend,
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
      extra_applications: [:logger],
      mod: {Backend.Application, []}
    ]
  end

  defp deps do
    [
      {:calc_proto, in_umbrella: true},
      {:calc_add, in_umbrella: true},
      {:calc_sub, in_umbrella: true},
      {:calc_mul, in_umbrella: true},
      {:calc_div, in_umbrella: true},
      {:grpc, "~> 1.1"},
      {:grpc_server, "~> 1.1"},
      {:ecto_sql, "~> 3.15"},
      {:postgrex, "~> 0.23.1"},
      {:redix, "~> 1.10"}
    ]
  end
end
