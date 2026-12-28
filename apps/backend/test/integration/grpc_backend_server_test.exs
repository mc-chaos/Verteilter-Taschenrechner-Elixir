defmodule Backend.Grpc.BackendServerTest do
  use ExUnit.Case, async: false

  alias Backend.Grpc.BackendServer
  alias Backend.TestSupport
  alias Calculator.V1

  alias Calculator.V1.{
    CalculateRequest,
    CalculateResponse,
    GetResultRequest,
    HistoryRequest,
    HistoryResponse,
    ValidateRequest,
    ValidateResponse
  }

  @connect_timeout_ms 5_000
  @connect_retry_interval_ms 50

  setup do
    TestSupport.reset_database()
    TestSupport.clear_stream()
    :ok
  end

  describe "Validate/2" do
    test "accepts valid operands, including negative, signed, 100-digit and division inputs" do
      assert BackendServer.validate(%ValidateRequest{left: "2", right: "3", operator: "+"}, nil) ==
               %ValidateResponse{valid: true, error: ""}

      assert BackendServer.validate(
               %ValidateRequest{left: "-4", right: "+2", operator: "*"},
               nil
             ) == %ValidateResponse{valid: true, error: ""}

      assert BackendServer.validate(
               %ValidateRequest{
                 left: String.duplicate("9", 100),
                 right: "1",
                 operator: "/"
               },
               nil
             ) == %ValidateResponse{valid: true, error: ""}
    end

    test "rejects invalid operands and operators with the field in the message" do
      cases = [
        {%ValidateRequest{left: "0", right: "3", operator: "+"}, "left must not be zero"},
        {%ValidateRequest{left: "3", right: "0", operator: "/"}, "right must not be zero"},
        {%ValidateRequest{left: "abc", right: "3", operator: "+"}, "left must be an integer"},
        {%ValidateRequest{left: "3", right: "1.5", operator: "+"}, "right must be an integer"},
        {%ValidateRequest{left: nil, right: "3", operator: "+"},
         "left must be an integer string"},
        {%ValidateRequest{
           left: String.duplicate("9", 101),
           right: "3",
           operator: "+"
         }, "left must have at most 100 digits"},
        {%ValidateRequest{
           left: "3",
           right: String.duplicate("9", 101),
           operator: "+"
         }, "right must have at most 100 digits"},
        {%ValidateRequest{left: "2", right: "3", operator: "%"},
         "operator must be one of +, -, *, /"}
      ]

      for {request, message} <- cases do
        assert BackendServer.validate(request, nil) ==
                 %ValidateResponse{valid: false, error: message}
      end
    end
  end

  describe "Calculate/2" do
    test "persists a completed calculation, echoes the correlation id and stores the user id" do
      id = Ecto.UUID.generate()

      response =
        BackendServer.calculate(
          %CalculateRequest{
            id: id,
            left: "2",
            right: "3",
            operator: "+",
            user_id: "user-a"
          },
          nil
        )

      assert response == %CalculateResponse{
               id: id,
               status: "completed",
               result: "5",
               error: ""
             }

      assert {:ok, row} = Backend.Calculations.get(id)
      assert row.id == id
      assert row.left == "2"
      assert row.right == "3"
      assert row.operator == "+"
      assert row.status == "completed"
      assert row.result == "5"
      assert row.error == nil
      assert is_binary(row.inserted_at)
      assert TestSupport.fetch_schema!(id).user_id == "user-a"
    end

    test "generates a UUIDv4 correlation id when the request has none" do
      response =
        BackendServer.calculate(
          %CalculateRequest{left: "7", right: "2", operator: "/", user_id: "user-a"},
          nil
        )

      assert response.status == "completed"
      assert response.result == "3"
      assert {:ok, _uuid} = Ecto.UUID.cast(response.id)
      assert response.id != ""
      assert {:ok, row} = Backend.Calculations.get(response.id)
      assert row.result == "3"
    end

    test "uses the correlation id from gRPC metadata when the request id is empty" do
      id = Ecto.UUID.generate()
      stream = %{headers: %{"x-correlation-id" => id}}

      response =
        BackendServer.calculate(
          %CalculateRequest{left: "4", right: "5", operator: "*", user_id: "user-a"},
          stream
        )

      assert %CalculateResponse{id: ^id, status: "completed", result: "20", error: ""} =
               response

      assert {:ok, row} = Backend.Calculations.get(id)
      assert row.result == "20"
    end

    test "computes each operator, truncates division toward zero, accepts zero result and 100 digits" do
      too_long_result = "1" <> String.duplicate("0", 100)

      cases = [
        {"2", "3", "+", "5"},
        {"6", "7", "*", "42"},
        {"3", "3", "-", "0"},
        {"7", "2", "/", "3"},
        {"-7", "2", "/", "-3"},
        {"-4", "2", "+", "-2"},
        {String.duplicate("9", 100), "1", "+", too_long_result}
      ]

      for {left, right, operator, expected} <- cases do
        id = Ecto.UUID.generate()

        response =
          BackendServer.calculate(
            %CalculateRequest{
              id: id,
              left: left,
              right: right,
              operator: operator,
              user_id: "user-a"
            },
            nil
          )

        assert response == %CalculateResponse{
                 id: id,
                 status: "completed",
                 result: expected,
                 error: ""
               }

        assert {:ok, row} = Backend.Calculations.get(id)
        assert row.status == "completed"
        assert row.result == expected
      end
    end

    test "rejects invalid input before creating a row or a stream entry" do
      cases = [
        {%CalculateRequest{left: "0", right: "3", operator: "+"}, "left must not be zero"},
        {%CalculateRequest{left: "3", right: "0", operator: "/"}, "right must not be zero"},
        {%CalculateRequest{left: "2", right: "3", operator: "%"},
         "operator must be one of +, -, *, /"},
        {%CalculateRequest{
           left: String.duplicate("9", 101),
           right: "1",
           operator: "+"
         }, "left must have at most 100 digits"}
      ]

      for {request, expected_error} <- cases do
        id = Ecto.UUID.generate()
        request = %{request | id: id, user_id: "user-a"}

        assert BackendServer.calculate(request, nil) == %CalculateResponse{
                 id: id,
                 status: "failed",
                 result: "",
                 error: expected_error
               }
      end

      assert TestSupport.row_count() == 0
      assert TestSupport.stream_entries() == []
    end

    test "rejects operands and operator that would only match after positional reordering" do
      id = Ecto.UUID.generate()

      response =
        BackendServer.calculate(
          %CalculateRequest{
            id: id,
            left: "+",
            right: "2",
            operator: "3",
            user_id: "user-a"
          },
          nil
        )

      assert response.id == id
      assert response.status == "failed"
      assert response.result == ""
      assert response.error in ["operator must be one of +, -, *, /", "left must be an integer"]

      assert Backend.Calculations.get(id) == {:error, :not_found}
      assert TestSupport.row_count() == 0
      assert TestSupport.stream_entries() == []
    end
  end

  describe "GetResult/2" do
    test "returns pending, completed and failed rows" do
      pending_id = Ecto.UUID.generate()
      TestSupport.accepted_row!(id: pending_id, user_id: "user-a")

      pending = BackendServer.get_result(%GetResultRequest{id: pending_id}, nil)

      assert %V1.Calculation{
               id: ^pending_id,
               left: "2",
               right: "3",
               operator: "+",
               status: "pending",
               result: "",
               error: ""
             } = pending

      assert pending.inserted_at != ""

      assert {:ok, _row} = Backend.Calculations.complete(pending_id, "5")
      completed = BackendServer.get_result(%GetResultRequest{id: pending_id}, nil)
      assert {:ok, completed_row} = Backend.Calculations.get(pending_id)

      assert %V1.Calculation{
               id: ^pending_id,
               left: "2",
               right: "3",
               operator: "+",
               status: "completed",
               result: "5",
               error: ""
             } = completed

      assert completed.inserted_at == completed_row.inserted_at

      failed_id = Ecto.UUID.generate()
      TestSupport.accepted_row!(id: failed_id, user_id: "user-a")
      assert {:ok, _row} = Backend.Calculations.fail(failed_id, "calc_div unreachable")
      failed = BackendServer.get_result(%GetResultRequest{id: failed_id}, nil)

      assert %V1.Calculation{
               id: ^failed_id,
               status: "failed",
               result: "",
               error: "calc_div unreachable"
             } = failed
    end

    test "exposes the owning user id on GetResult and History rows" do
      id = Ecto.UUID.generate()
      TestSupport.accepted_row!(id: id, user_id: "user-a")

      assert BackendServer.get_result(%GetResultRequest{id: id}, nil).user_id == "user-a"

      assert [%V1.Calculation{user_id: "user-a"}] =
               BackendServer.history(%HistoryRequest{user_id: "user-a"}, nil).calculations
    end

    test "denies another user while the owner and an empty user id still get the row" do
      id = Ecto.UUID.generate()
      TestSupport.accepted_row!(id: id, user_id: "user-a")

      assert BackendServer.get_result(%GetResultRequest{id: id, user_id: "user-b"}, nil) ==
               %V1.Calculation{}

      assert %V1.Calculation{id: ^id, user_id: "user-a"} =
               BackendServer.get_result(%GetResultRequest{id: id, user_id: "user-a"}, nil)

      assert %V1.Calculation{id: ^id, user_id: "user-a"} =
               BackendServer.get_result(%GetResultRequest{id: id, user_id: ""}, nil)
    end

    test "returns an empty calculation for an unknown or malformed id" do
      assert BackendServer.get_result(
               %GetResultRequest{id: Ecto.UUID.generate()},
               nil
             ) == %V1.Calculation{}

      assert BackendServer.get_result(%GetResultRequest{id: "not-a-uuid"}, nil) ==
               %V1.Calculation{}
    end
  end

  describe "History/2" do
    test "returns the newest 10 entries for one user, excludes the requested id and honours limit" do
      base = ~U[2026-12-20 12:00:00.000000Z]

      user_a =
        for i <- 1..12 do
          id = Ecto.UUID.generate()
          TestSupport.accepted_row!(id: id, user_id: "user-a", left: Integer.to_string(i))
          TestSupport.set_inserted_at!(id, DateTime.add(base, i, :second))
          id
        end

      for i <- 1..2 do
        id = Ecto.UUID.generate()
        TestSupport.accepted_row!(id: id, user_id: "user-b")
        TestSupport.set_inserted_at!(id, DateTime.add(base, 100 + i, :second))
      end

      newest_first = Enum.reverse(user_a)

      default = BackendServer.history(%HistoryRequest{user_id: "user-a", limit: 0}, nil)
      default_ids = Enum.map(default.calculations, & &1.id)
      assert default_ids == Enum.take(newest_first, 10)
      assert length(default_ids) == 10
      assert Enum.all?(default_ids, &(&1 in user_a))

      limited = BackendServer.history(%HistoryRequest{user_id: "user-a", limit: 3}, nil)
      assert Enum.map(limited.calculations, & &1.id) == Enum.take(newest_first, 3)

      excluded =
        BackendServer.history(
          %HistoryRequest{user_id: "user-a", exclude_id: hd(newest_first), limit: 0},
          nil
        )

      excluded_ids = Enum.map(excluded.calculations, & &1.id)
      refute hd(newest_first) in excluded_ids
      assert excluded_ids == Enum.slice(newest_first, 1, 10)

      user_b = BackendServer.history(%HistoryRequest{user_id: "user-b", limit: 0}, nil)
      user_b_ids = Enum.map(user_b.calculations, & &1.id)
      assert length(user_b_ids) == 2
      assert Enum.all?(user_b_ids, &(&1 not in user_a))
    end

    test "returns at most 10 rows across all users when user_id is empty" do
      base = ~U[2026-12-20 12:00:00.000000Z]

      ids =
        for i <- 1..11 do
          id = Ecto.UUID.generate()
          user_id = if rem(i, 2) == 0, do: "user-a", else: "user-b"
          TestSupport.accepted_row!(id: id, user_id: user_id)
          TestSupport.set_inserted_at!(id, DateTime.add(base, i, :second))
          id
        end

      response = BackendServer.history(%HistoryRequest{user_id: "", limit: 0}, nil)
      assert Enum.map(response.calculations, & &1.id) == ids |> Enum.reverse() |> Enum.take(10)
    end
  end

  describe "gRPC socket round-trip" do
    test "answers Validate, Calculate, GetResult and History over the configured port" do
      port = Backend.Application.port()
      channel = connect(port)
      id = Ecto.UUID.generate()

      try do
        assert {:ok, %ValidateResponse{valid: true, error: ""}} =
                 V1.Backend.Stub.validate(
                   channel,
                   %ValidateRequest{left: "2", right: "3", operator: "+"},
                   timeout: 2_000
                 )

        assert {:ok, %CalculateResponse{id: ^id, status: "completed", result: "5", error: ""}} =
                 V1.Backend.Stub.calculate(
                   channel,
                   %CalculateRequest{
                     id: id,
                     left: "2",
                     right: "3",
                     operator: "+",
                     user_id: "user-a"
                   },
                   timeout: 2_000
                 )

        assert {:ok, %V1.Calculation{id: ^id, status: "completed", result: "5", error: ""}} =
                 V1.Backend.Stub.get_result(
                   channel,
                   %GetResultRequest{id: id},
                   timeout: 2_000
                 )

        assert {:ok, %HistoryResponse{calculations: [%V1.Calculation{id: ^id}]}} =
                 V1.Backend.Stub.history(
                   channel,
                   %HistoryRequest{user_id: "user-a"},
                   timeout: 2_000
                 )

        assert TestSupport.stream_entry(id) != nil
      after
        GRPC.Stub.disconnect(channel)
      end
    end
  end

  defp connect(port) do
    connect_until(port, System.monotonic_time(:millisecond) + @connect_timeout_ms)
  end

  defp connect_until(port, deadline) do
    case GRPC.Stub.connect("localhost:#{port}", adapter: GRPC.Client.Adapters.Mint) do
      {:ok, channel} ->
        channel

      {:error, reason} ->
        if System.monotonic_time(:millisecond) < deadline do
          Process.sleep(@connect_retry_interval_ms)
          connect_until(port, deadline)
        else
          flunk(
            "could not connect to the backend gRPC listener on localhost:#{port} " <>
              "within #{@connect_timeout_ms} ms: #{inspect(reason)}"
          )
        end
    end
  end
end
