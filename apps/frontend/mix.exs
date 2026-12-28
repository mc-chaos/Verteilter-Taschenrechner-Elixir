defmodule Frontend.MixProject do
  use Mix.Project

  @version "0.2.0"

  def project do
    [
      app: :frontend,
      version: @version,
      build_embedded: Mix.env() == :prod,
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  defp deps, do: []
end
