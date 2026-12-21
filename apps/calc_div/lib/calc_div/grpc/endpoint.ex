defmodule CalcDiv.Grpc.Endpoint do
  @moduledoc false

  use GRPC.Endpoint

  run(CalcDiv.Grpc.CalculatorServer)
end
