defmodule CalcAdd.Grpc.Endpoint do
  @moduledoc false

  use GRPC.Endpoint

  run(CalcAdd.Grpc.CalculatorServer)
end
