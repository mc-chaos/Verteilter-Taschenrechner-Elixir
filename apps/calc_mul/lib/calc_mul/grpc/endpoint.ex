defmodule CalcMul.Grpc.Endpoint do
  @moduledoc false

  use GRPC.Endpoint

  run(CalcMul.Grpc.CalculatorServer)
end
