defmodule Backend.Grpc.Endpoint do
  @moduledoc false

  use GRPC.Endpoint

  run(Backend.Grpc.BackendServer)
end
