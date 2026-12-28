defmodule CalcMul.MixProject do
  use Mix.Project

  @version "0.2.0"

  def project do
    [
      app: :calc_mul,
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
      mod: {CalcMul.Application, []}
    ]
  end

  defp deps do
    [
      {:calc_proto, in_umbrella: true},
      {:grpc_server, "~> 1.1"}
    ]
  end
end
