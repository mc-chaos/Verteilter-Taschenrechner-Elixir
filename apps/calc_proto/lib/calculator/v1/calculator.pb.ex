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

defmodule Calculator.V1.Actor do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.Actor",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :subject, 1, type: :string
  field :roles, 2, repeated: true, type: :string
end

defmodule Calculator.V1.JobRequest do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.JobRequest",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :left, 1, type: :string
  field :right, 2, type: :string
  field :operator, 3, type: :string
  field :actor, 4, type: Calculator.V1.Actor
end

defmodule Calculator.V1.JobResponse do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.JobResponse",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :id, 1, type: :string
  field :result, 2, type: :string
end

defmodule Calculator.V1.ValidateRequest do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.ValidateRequest",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :left, 1, type: :string
  field :right, 2, type: :string
  field :operator, 3, type: :string
end

defmodule Calculator.V1.ValidateResponse do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.ValidateResponse",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :left, 1, type: :string
  field :right, 2, type: :string
  field :operator, 3, type: :string
end

defmodule Calculator.V1.Calculation do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.Calculation",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :id, 1, type: :string
  field :left, 2, type: :string
  field :right, 3, type: :string
  field :operator, 4, type: :string
  field :status, 5, type: :string
  field :result, 6, type: :string
  field :error, 7, type: :string
  field :inserted_at, 8, type: :string, json_name: "insertedAt"
  field :user_id, 9, type: :string, json_name: "userId"
end

defmodule Calculator.V1.ResultRequest do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.ResultRequest",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :id, 1, type: :string
  field :actor, 2, type: Calculator.V1.Actor
end

defmodule Calculator.V1.ResultResponse do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.ResultResponse",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :calculation, 1, type: Calculator.V1.Calculation
end

defmodule Calculator.V1.HistoryRequest do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.HistoryRequest",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :exclude_id, 1, type: :string, json_name: "excludeId"
  field :actor, 2, type: Calculator.V1.Actor
end

defmodule Calculator.V1.HistoryResponse do
  @moduledoc false

  use Protobuf,
    full_name: "calculator.v1.HistoryResponse",
    protoc_gen_elixir_version: "0.17.1",
    syntax: :proto3

  field :calculations, 1, repeated: true, type: Calculator.V1.Calculation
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

defmodule Calculator.V1.Backend.Service do
  @moduledoc false

  use GRPC.Service, name: "calculator.v1.Backend", protoc_gen_elixir_version: "0.17.1"

  rpc :Calculate, Calculator.V1.JobRequest, Calculator.V1.JobResponse

  rpc :Validate, Calculator.V1.ValidateRequest, Calculator.V1.ValidateResponse

  rpc :GetResult, Calculator.V1.ResultRequest, Calculator.V1.ResultResponse

  rpc :History, Calculator.V1.HistoryRequest, Calculator.V1.HistoryResponse
end

defmodule Calculator.V1.Backend.Stub do
  @moduledoc false

  use GRPC.Stub, service: Calculator.V1.Backend.Service
end
