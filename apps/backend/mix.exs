defmodule Backend.MixProject do
  use Mix.Project

  def project do
    [
      app: :backend,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps()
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
      {:calc_add, in_umbrella: true},
      {:calc_sub, in_umbrella: true},
      {:calc_mul, in_umbrella: true},
      {:calc_div, in_umbrella: true}
    ]
  end
end
