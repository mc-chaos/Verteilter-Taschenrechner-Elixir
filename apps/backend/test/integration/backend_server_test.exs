defmodule Backend.ServerTest do
  use ExUnit.Case, async: false

  alias Backend.{Calculations, Job, Server, TestSupport}

  @moduletag timeout: 20_000

  setup do
    TestSupport.reset_database()
    TestSupport.clear_stream()
    :ok
  end

  describe "calculate/4" do
    test "calculates, persists and publishes the result with the correlation id" do
      id = Ecto.UUID.generate()

      assert Server.calculate("2", "3", "+", id: id, user_id: "user-a") ==
               {:ok, %{id: id, result: "5"}}

      assert {:ok, row} = Calculations.get(id)
      assert row.status == "completed"
      assert row.result == "5"
      assert row.error == nil
      assert TestSupport.fetch_schema!(id).user_id == "user-a"
      assert TestSupport.stream_entry(id) != nil
    end

    test "accepts a Backend.Job struct" do
      id = Ecto.UUID.generate()
      job = %Job{id: id, left: 6, right: 7, operator: "*", user_id: "user-a"}

      assert Server.calculate(job) == {:ok, %{id: id, result: "42"}}
      assert {:ok, row} = Calculations.get(id)
      assert row.status == "completed"
      assert row.result == "42"
      assert TestSupport.fetch_schema!(id).user_id == "user-a"
    end

    test "rejects invalid input without creating a row or stream entry" do
      id = Ecto.UUID.generate()

      assert Server.calculate("0", "3", "+", id: id, user_id: "user-a") ==
               {:error, "left must not be zero"}

      assert Server.calculate("3", "0", "/", id: Ecto.UUID.generate(), user_id: "user-a") ==
               {:error, "right must not be zero"}

      assert Server.calculate("2", "3", "%", id: Ecto.UUID.generate(), user_id: "user-a") ==
               {:error, "operator must be one of +, -, *, /"}

      assert Server.calculate(
               String.duplicate("9", 101),
               "1",
               "+",
               id: Ecto.UUID.generate(),
               user_id: "user-a"
             ) == {:error, "left must have at most 100 digits"}

      assert Calculations.get(id) == {:error, :not_found}
      assert TestSupport.row_count() == 0
      assert TestSupport.stream_entries() == []
    end

    test "marks the pending row failed when the calc service is unreachable" do
      id = Ecto.UUID.generate()

      TestSupport.with_env(
        %{"CALC_ADD_HOST" => "127.0.0.1", "CALC_ADD_GRPC_PORT" => "1"},
        fn ->
          assert {:error, message} =
                   Server.calculate("2", "3", "+", id: id, user_id: "user-a")

          assert message =~ "could not reach calc_add"

          assert {:ok, row} = Calculations.get(id)
          assert row.status == "failed"
          assert row.result == nil
          assert row.error == message
          assert TestSupport.stream_entry(id) == nil
        end
      )
    end
  end

  describe "bounded worker pool" do
    test "rejects a job with backend is busy when workers and pending queue are exhausted" do
      name = :"backend_busy_#{System.unique_integer([:positive])}"
      {:ok, pid} = Server.start_link(name: name, max_workers: 0, max_pending: 0)

      try do
        id = Ecto.UUID.generate()

        assert Server.calculate("2", "3", "+",
                 id: id,
                 user_id: "user-a",
                 server: name
               ) == {:error, "backend is busy, try again later"}

        assert Calculations.get(id) == {:error, :not_found}
        assert TestSupport.row_count() == 0
        assert TestSupport.stream_entries() == []
      after
        GenServer.stop(pid)
      end
    end

    test "queues up to max_pending jobs and rejects the next one with backend is busy" do
      name = :"backend_queue_#{System.unique_integer([:positive])}"

      {:ok, listen} =
        :gen_tcp.listen(0, [:binary, active: false, reuseaddr: true, ip: {127, 0, 0, 1}])

      {:ok, port} = :inet.port(listen)

      acceptor =
        Task.async(fn ->
          {:ok, socket} = :gen_tcp.accept(listen)

          receive do
            :close -> :gen_tcp.close(socket)
          end
        end)

      {:ok, pid} = Server.start_link(name: name, max_workers: 1, max_pending: 1)

      first_id = Ecto.UUID.generate()
      second_id = Ecto.UUID.generate()
      third_id = Ecto.UUID.generate()

      try do
        TestSupport.with_env(
          %{"CALC_ADD_HOST" => "127.0.0.1", "CALC_ADD_GRPC_PORT" => Integer.to_string(port)},
          fn ->
            first =
              Task.async(fn ->
                Server.calculate("2", "3", "+",
                  id: first_id,
                  user_id: "user-a",
                  server: name
                )
              end)

            wait_for_row!(first_id)

            second =
              Task.async(fn ->
                Server.calculate("2", "3", "+",
                  id: second_id,
                  user_id: "user-a",
                  server: name
                )
              end)

            wait_for_row!(second_id)

            assert Server.calculate("2", "3", "+",
                     id: third_id,
                     user_id: "user-a",
                     server: name
                   ) == {:error, "backend is busy, try again later"}

            assert Calculations.get(third_id) == {:error, :not_found}

            send(acceptor.pid, :close)
            Task.await(acceptor, 5_000)
            :gen_tcp.close(listen)

            assert {:error, first_error} = Task.await(first, 10_000)
            assert first_error =~ "could not"
            assert {:error, second_error} = Task.await(second, 10_000)
            assert second_error =~ "could not"
          end
        )
      after
        GenServer.stop(pid)

        if Process.alive?(acceptor.pid) do
          send(acceptor.pid, :close)
        end

        :gen_tcp.close(listen)
      end
    end
  end

  defp wait_for_row!(id) do
    wait_for_row!(id, System.monotonic_time(:millisecond) + 2_000)
  end

  defp wait_for_row!(id, deadline) do
    case Calculations.get(id) do
      {:ok, _row} ->
        :ok

      {:error, :not_found} ->
        if System.monotonic_time(:millisecond) < deadline do
          Process.sleep(5)
          wait_for_row!(id, deadline)
        else
          flunk("expected a pending row for #{id} within 2000 ms")
        end
    end
  end
end
