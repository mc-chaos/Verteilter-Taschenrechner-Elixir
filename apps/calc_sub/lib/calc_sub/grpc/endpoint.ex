defmodule CalcSub.Grpc.Endpoint do
  @moduledoc false

  use GRPC.Endpoint

  run(CalcSub.Grpc.CalculatorServer)
end
