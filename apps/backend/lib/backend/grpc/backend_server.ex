defmodule Backend.Grpc.BackendServer do
  @moduledoc """
  gRPC server for `calculator.v1.Backend` (`Calculate`, `Validate`,
  `GetResult`, `History`).

  Delegates to `Backend.Server`, `Backend.Validation` and
  `Backend.Calculations`. Errors are returned as failed responses whose
  message keeps the documented prefixes (`"backend is busy"`,
  `"backend unreachable"`, `"could not"`) so the API can map them to 503.
  """

  use GRPC.Server, service: Calculator.V1.Backend.Service
  require Logger

  alias Backend.{Calculations, Server, Telemetry, Validation}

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

  @doc "Handles a `Calculate` request."
  @spec calculate(CalculateRequest.t(), GRPC.Server.Stream.t() | nil) :: CalculateResponse.t()
  def calculate(%CalculateRequest{} = request, stream) do
    id = resolve_correlation_id(request, stream)
    traceparent = stream_traceparent(stream)

    opts = [
      id: id,
      user_id: request.user_id,
      traceparent: traceparent
    ]

    case Server.calculate(request.left, request.right, request.operator, opts) do
      {:ok, %{id: result_id, result: result}} ->
        %CalculateResponse{
          id: to_text(result_id || id),
          status: "completed",
          result: to_text(result),
          error: ""
        }

      {:error, message} ->
        %CalculateResponse{
          id: to_text(id),
          status: "failed",
          result: "",
          error: to_text(message)
        }
    end
  rescue
    error ->
      log_failure(
        "calculate",
        safe_request_id(request),
        stream_traceparent(stream),
        Exception.message(error)
      )

      %CalculateResponse{
        id: safe_request_id(request),
        status: "failed",
        result: "",
        error: "could not calculate"
      }
  catch
    kind, reason ->
      log_failure(
        "calculate",
        safe_request_id(request),
        stream_traceparent(stream),
        inspect({kind, reason})
      )

      %CalculateResponse{
        id: safe_request_id(request),
        status: "failed",
        result: "",
        error: "could not calculate"
      }
  end

  @doc "Handles a `Validate` request."
  @spec validate(ValidateRequest.t(), GRPC.Server.Stream.t() | nil) :: ValidateResponse.t()
  def validate(%ValidateRequest{} = request, _stream) do
    case Validation.validate(request.left, request.right, request.operator) do
      {:ok, {_left, _right}} ->
        %ValidateResponse{valid: true, error: ""}

      {:error, message} ->
        %ValidateResponse{valid: false, error: to_text(message)}
    end
  end

  @doc "Handles a `GetResult` request."
  @spec get_result(GetResultRequest.t(), GRPC.Server.Stream.t() | nil) :: Calculation.t()
  def get_result(%GetResultRequest{} = request, stream) do
    case Calculations.get(request.id, request.user_id) do
      {:ok, row} ->
        to_proto(row)

      {:error, :not_found} ->
        %Calculation{}
    end
  rescue
    error ->
      log_failure(
        "get_result",
        safe_request_id(request),
        stream_traceparent(stream),
        Exception.message(error)
      )

      %Calculation{
        id: safe_request_id(request),
        status: "failed",
        error: "could not load result"
      }
  catch
    kind, reason ->
      log_failure(
        "get_result",
        safe_request_id(request),
        stream_traceparent(stream),
        inspect({kind, reason})
      )

      %Calculation{
        id: safe_request_id(request),
        status: "failed",
        error: "could not load result"
      }
  end

  @doc "Handles a `History` request."
  @spec history(HistoryRequest.t(), GRPC.Server.Stream.t() | nil) :: HistoryResponse.t()
  def history(%HistoryRequest{} = request, stream) do
    opts = [
      user_id: presence(request.user_id),
      exclude_id: presence(request.exclude_id),
      limit: request.limit
    ]

    rows = Calculations.history(opts)
    %HistoryResponse{calculations: Enum.map(rows, &to_proto/1)}
  rescue
    error ->
      log_failure(
        "history",
        to_text(request.exclude_id),
        stream_traceparent(stream),
        Exception.message(error)
      )

      %HistoryResponse{calculations: []}
  catch
    kind, reason ->
      log_failure(
        "history",
        to_text(request.exclude_id),
        stream_traceparent(stream),
        inspect({kind, reason})
      )

      %HistoryResponse{calculations: []}
  end

  defp to_proto(row) do
    %Calculation{
      id: to_text(row[:id] || row["id"]),
      left: to_text(row[:left] || row["left"]),
      right: to_text(row[:right] || row["right"]),
      operator: to_text(row[:operator] || row["operator"]),
      status: to_text(row[:status] || row["status"]),
      result: to_text(row[:result] || row["result"]),
      error: to_text(row[:error] || row["error"]),
      inserted_at: to_text(row[:inserted_at] || row["inserted_at"]),
      user_id: to_text(row[:user_id] || row["user_id"])
    }
  end

  defp resolve_correlation_id(%CalculateRequest{id: id}, stream) do
    case presence(id) do
      nil ->
        case Telemetry.extract_correlation_id(stream_headers(stream)) do
          nil -> Ecto.UUID.generate()
          value -> value
        end

      value ->
        value
    end
  end

  defp stream_traceparent(stream) do
    Telemetry.extract(stream_headers(stream))
  end

  defp stream_headers(nil), do: %{}

  defp stream_headers(stream) when is_map(stream) do
    Map.get(stream, :http_request_headers) || Map.get(stream, :request_headers) ||
      Map.get(stream, :headers) || %{}
  end

  defp stream_headers(_stream), do: %{}

  defp safe_request_id(%{id: id}), do: to_text(id)

  defp log_failure(operation, correlation_id, traceparent, detail) do
    Logger.warning(
      "Backend #{operation} failed: #{detail}",
      correlation_id: presence(correlation_id),
      trace_id: Telemetry.trace_id(traceparent)
    )
  end

  defp presence(nil), do: nil
  defp presence(""), do: nil
  defp presence(value), do: value

  defp to_text(nil), do: ""
  defp to_text(value) when is_binary(value), do: value
  defp to_text(value), do: to_string(value)
end
