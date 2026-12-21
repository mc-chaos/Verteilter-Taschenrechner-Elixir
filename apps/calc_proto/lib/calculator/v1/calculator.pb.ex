defmodule Calculator.V1.CalculateRequest do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.CalculateRequest",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :left, 1, type: :string
  field :right, 2, type: :string
  field :operator, 3, type: :string
end

defmodule Calculator.V1.CalculateResponse do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.CalculateResponse",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :result, 1, type: :string
end

defmodule Calculator.V1.Calculator.Service do
  @moduledoc false

  use GRPC.Service, name: "calculator.v1.Calculator", protoc_gen_elixir_version: "0.17.1"

  rpc :Calculate, Calculator.V1.CalculateRequest, Calculator.V1.CalculateResponse
end

defmodule Calculator.V1.Calculator.Stub do
  @moduledoc false

  use GRPC.Stub, service: Calculator.V1.Calculator.Service
end
