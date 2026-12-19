defmodule VerteilterTaschenrechner.MixProject do
  use Mix.Project

  def project do
    [
      apps_path: "apps",
      version: "0.2.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  # Target runtime is OTP 27.
  # Run "mix help deps" for examples and options.
  defp deps do
    [
      {:stream_data, "~> 1.1", only: :test}
    ]
  end
end
