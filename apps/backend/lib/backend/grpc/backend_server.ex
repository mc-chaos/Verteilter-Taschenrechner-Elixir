defmodule Backend.Grpc.BackendServer do
  @moduledoc """
  gRPC server for the frontend port (`calculator.v1.Backend`).

  Every method delegates to the existing backend modules: `Backend.Server`
  for a calculation job, `Backend.Validation` for the input check and
  `Backend.Calculations` for reads. No logic is duplicated here.

  Backend errors become gRPC statuses so the frontend can map them back to
  the documented HTTP contract (ADR-0006): invalid input is
  `INVALID_ARGUMENT`, a full pool `RESOURCE_EXHAUSTED`, an unavailable
  database `UNAVAILABLE` and an unknown row `NOT_FOUND`.

  The correlation ID from the `x-correlation-id` metadata becomes Logger
  metadata, and the W3C `traceparent` is handed to `Backend.Server` so the
  trace continues in the worker process.
  """

  use GRPC.Server, service: Calculator.V1.Backend.Service

  require Logger

  alias Backend.{Calculations, Server, Validation}

  @database_unavailable "backend unreachable: database unavailable"

  def calculate(%Calculator.V1.JobRequest{} = request, stream) do
    attach_metadata(stream)

    case Server.calculate(
           request.left,
           request.right,
           request.operator,
           actor(request.actor),
           traceparent(stream)
         ) do
      {:ok, %{id: id, result: result}} ->
        %Calculator.V1.JobResponse{id: id, result: result}

      {:error, message} ->
        raise GRPC.RPCError, status: calculate_status(message), message: message
    end
  end

  def validate(%Calculator.V1.ValidateRequest{} = request, stream) do
    attach_metadata(stream)

    case Validation.validate(request.left, request.right, request.operator) do
      {:ok, {left, right, operator}} ->
        %Calculator.V1.ValidateResponse{
          left: Integer.to_string(left),
          right: Integer.to_string(right),
          operator: operator
        }

      {:error, message} ->
        raise GRPC.RPCError, status: :invalid_argument, message: message
    end
  end

  def get_result(%Calculator.V1.ResultRequest{} = request, stream) do
    attach_metadata(stream)

    with_database_errors(fn ->
      case Calculations.get(request.id, actor(request.actor)) do
        {:ok, entry} ->
          %Calculator.V1.ResultResponse{calculation: to_proto(entry)}

        {:error, :not_found} ->
          raise GRPC.RPCError, status: :not_found, message: "calculation not found"
      end
    end)
  end

  def history(%Calculator.V1.HistoryRequest{} = request, stream) do
    attach_metadata(stream)

    with_database_errors(fn ->
      calculations =
        request.exclude_id
        |> Calculations.history(actor(request.actor))
        |> Enum.map(&to_proto/1)

      %Calculator.V1.HistoryResponse{calculations: calculations}
    end)
  end

  # A missing cache or connection must not crash the gRPC handler; it is
  # answered with the same unreachable status the old RPC path produced.
  defp with_database_errors(fun) do
    fun.()
  rescue
    error in [DBConnection.ConnectionError, Postgrex.Error] ->
      Logger.error("backend gRPC: database unavailable: #{Exception.message(error)}")
      raise GRPC.RPCError, status: :unavailable, message: @database_unavailable
  end

  defp calculate_status("backend is busy" <> _rest), do: :resource_exhausted
  defp calculate_status("backend unreachable" <> _rest), do: :unavailable
  defp calculate_status("could not" <> _rest), do: :unavailable
  defp calculate_status(_message), do: :invalid_argument

  defp actor(nil), do: nil

  defp actor(%Calculator.V1.Actor{subject: subject, roles: roles}) do
    if blank?(subject) and roles == [] do
      nil
    else
      %{subject: subject, roles: roles}
    end
  end

  defp blank?(value), do: value in [nil, ""]

  defp to_proto(entry) do
    %Calculator.V1.Calculation{
      id: value(entry, "id"),
      left: value(entry, "left"),
      right: value(entry, "right"),
      operator: value(entry, "operator"),
      status: value(entry, "status"),
      result: value(entry, "result"),
      error: value(entry, "error"),
      inserted_at: value(entry, "inserted_at"),
      user_id: value(entry, "user_id")
    }
  end

  defp value(entry, key), do: Map.get(entry, key) || ""

  defp attach_metadata(stream) do
    case header(stream, "x-correlation-id") do
      nil -> :ok
      correlation_id -> Logger.metadata(correlation_id: correlation_id)
    end
  end

  defp traceparent(stream) do
    case header(stream, "traceparent") do
      nil -> nil
      value -> [{"traceparent", value}]
    end
  end

  defp header(%{http_request_headers: headers}, name) when is_map(headers) do
    Map.get(headers, name)
  end

  defp header(_stream, _name), do: nil
end
