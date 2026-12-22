defmodule Backend.GrpcBackendServerTest.Endpoint do
  @moduledoc false

  use GRPC.Endpoint

  run(Backend.Grpc.BackendServer)
end

defmodule Backend.GrpcBackendServerTest do
  @moduledoc """
  Behaviour of the frontend-facing gRPC service (`calculator.v1.Backend`).

  The real `Backend.Grpc.BackendServer` runs behind a test endpoint on an
  ephemeral port and is called with the generated stub. Each test proves the
  delegation to `Backend.Server`, `Backend.Validation` or
  `Backend.Calculations` through its observable effect (a persisted row, a
  response message or a gRPC status).
  """

  use ExUnit.Case, async: false

  alias Backend.{Calculation, Calculations, Job, RedisConnection, Repo}
  alias Calculator.V1.{HistoryRequest, JobRequest, ResultRequest, ValidateRequest}

  @endpoint Backend.GrpcBackendServerTest.Endpoint

  @invalid_argument 3
  @not_found 5

  setup_all do
    start_supervised!({GRPC.Server.Supervisor, endpoint: @endpoint, port: 0, start_server: true})

    %{port: :ranch.get_port(inspect(@endpoint))}
  end

  setup %{port: port} do
    start_repo()
    start_redis()
    Ecto.Adapters.SQL.query!(Repo, "TRUNCATE TABLE calculations", [])

    {:ok, channel} =
      GRPC.Stub.connect("127.0.0.1:#{port}", adapter: GRPC.Client.Adapters.Mint)

    on_exit(fn -> GRPC.Stub.disconnect(channel) end)

    %{channel: channel}
  end

  test "calculate delegates to Backend.Server and persists the result", %{channel: channel} do
    request = %JobRequest{
      left: "2",
      right: "3",
      operator: "+",
      actor: %Calculator.V1.Actor{subject: "test-user", roles: []}
    }

    assert {:ok, %Calculator.V1.JobResponse{id: id, result: "5"}} =
             Calculator.V1.Backend.Stub.calculate(channel, request, timeout: 5_000)

    assert {:ok, _uuid} = Ecto.UUID.cast(id)
    assert %Calculation{status: "completed", result: "5"} = Repo.get!(Calculation, id)
  end

  test "calculate maps invalid input to INVALID_ARGUMENT", %{channel: channel} do
    request = %JobRequest{left: "abc", right: "3", operator: "+"}

    assert {:error, %GRPC.RPCError{status: @invalid_argument, message: message}} =
             Calculator.V1.Backend.Stub.calculate(channel, request, timeout: 5_000)

    assert message == "left operand must be an integer"
  end

  test "validate delegates to Backend.Validation and normalizes the input", %{channel: channel} do
    request = %ValidateRequest{left: " 2 ", right: "3", operator: "+"}

    assert {:ok, %Calculator.V1.ValidateResponse{left: "2", right: "3", operator: "+"}} =
             Calculator.V1.Backend.Stub.validate(channel, request, timeout: 5_000)
  end

  test "validate maps invalid input to INVALID_ARGUMENT", %{channel: channel} do
    request = %ValidateRequest{left: "abc", right: "3", operator: "+"}

    assert {:error, %GRPC.RPCError{status: @invalid_argument, message: message}} =
             Calculator.V1.Backend.Stub.validate(channel, request, timeout: 5_000)

    assert message == "left operand must be an integer"
  end

  test "get_result delegates to Backend.Calculations", %{channel: channel} do
    id = accepted("test-user")

    assert {:ok, %Calculator.V1.ResultResponse{calculation: calculation}} =
             Calculator.V1.Backend.Stub.get_result(
               channel,
               %ResultRequest{
                 id: id,
                 actor: %Calculator.V1.Actor{subject: "test-user", roles: []}
               },
               timeout: 5_000
             )

    assert calculation.id == id
    assert calculation.status == "completed"
    assert calculation.result == "5"
  end

  test "get_result maps an unknown id to NOT_FOUND", %{channel: channel} do
    request = %ResultRequest{id: Ecto.UUID.generate()}

    assert {:error, %GRPC.RPCError{status: @not_found, message: message}} =
             Calculator.V1.Backend.Stub.get_result(channel, request, timeout: 5_000)

    assert message == "calculation not found"
  end

  test "history delegates to Backend.Calculations and excludes the given id", %{channel: channel} do
    first = accepted("alice")
    Process.sleep(2)
    second = accepted("alice")

    actor = %Calculator.V1.Actor{subject: "alice", roles: []}

    assert {:ok, %Calculator.V1.HistoryResponse{calculations: calculations}} =
             Calculator.V1.Backend.Stub.history(
               channel,
               %HistoryRequest{actor: actor},
               timeout: 5_000
             )

    assert Enum.map(calculations, & &1.id) == [second, first]

    assert {:ok, %Calculator.V1.HistoryResponse{calculations: [only_first]}} =
             Calculator.V1.Backend.Stub.history(
               channel,
               %HistoryRequest{exclude_id: second, actor: actor},
               timeout: 5_000
             )

    assert only_first.id == first
  end

  defp accepted(subject) do
    job = %Job{
      id: Ecto.UUID.generate(),
      left: 2,
      right: 3,
      operator: "+",
      traceparent: nil,
      user_id: subject
    }

    {:ok, _calculation} = Calculations.accept(job)
    {:ok, _calculation} = Calculations.complete(job.id, 5)

    job.id
  end

  defp start_repo do
    if Process.whereis(Repo) == nil do
      start_supervised!(Repo)
    end
  end

  defp start_redis do
    if Process.whereis(RedisConnection) == nil do
      redis = Application.get_env(:backend, :redis, [])

      start_supervised!(
        {Redix,
         name: RedisConnection, host: redis[:host] || "localhost", port: redis[:port] || 6379}
      )
    end
  end
end
