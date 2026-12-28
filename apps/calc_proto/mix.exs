defmodule CalcProto.MixProject do
  use Mix.Project

  @version "0.2.0"

  def project do
    [
      app: :calc_proto,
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

  defp deps do
    [
      {:protobuf, "~> 0.17"},
      {:grpc, "~> 1.1"},
      {:mint, "~> 1.9"}
    ]
  end
end
