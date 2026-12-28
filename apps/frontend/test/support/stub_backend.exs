defmodule Frontend.StubBackend do
  @moduledoc false
  # Controlled backend gRPC server for failure-path tests. It answers every
  # Calculate with the documented "backend is busy" error so the API maps it
  # to HTTP 503.

  use GRPC.Server, service: Calculator.V1.Backend.Service

  alias Calculator.V1.{
    CalculateRequest,
    CalculateResponse,
    Calculation,
    GetResultRequest,
    HistoryRequest,
    HistoryResponse,
    ValidateRequest,
    ValidateResponse
  }

  def calculate(%CalculateRequest{id: id}, _stream) do
    %CalculateResponse{
      id: id,
      status: "failed",
      result: "",
      error: "backend is busy, try again later"
    }
  end

  def validate(%ValidateRequest{}, _stream), do: %ValidateResponse{valid: true, error: ""}

  def get_result(%GetResultRequest{}, _stream), do: %Calculation{}

  def history(%HistoryRequest{}, _stream), do: %HistoryResponse{calculations: []}
end

defmodule Frontend.StubBackend.Endpoint do
  @moduledoc false

  use GRPC.Endpoint

  run(Frontend.StubBackend)
end
