defmodule Backend.CalculationsAcceptanceTest do
  @moduledoc """
  Acceptance tests of the M5 persistence layer.

  A job is one PostgreSQL row whose lifecycle is carried in `status`: it is
  inserted as `"pending"` when accepted, becomes `"completed"` with the
  result, or `"failed"` with the error message. Needs a running PostgreSQL.
  """

  use ExUnit.Case, async: false

  alias Backend.{Calculation, Calculations, Job, Repo}

  setup do
    if Process.whereis(Repo) == nil do
      start_supervised!(Repo)
    end

    Ecto.Adapters.SQL.query!(Repo, "TRUNCATE TABLE calculations", [])

    :ok
  end

  test "an accepted job is one row that completes with the result" do
    job = job()
    {:ok, accepted} = Calculations.accept(job)

    assert accepted.id == job.id
    assert accepted.status == "pending"
    assert Repo.aggregate(Calculation, :count, :id) == 1

    {:ok, completed} = Calculations.complete(job.id, 5)
    assert completed.status == "completed"
    assert completed.result == "5"

    actor = %{subject: "test-user", roles: []}
    {:ok, entry} = Calculations.get(job.id, actor)
    assert entry["id"] == job.id
    assert entry["status"] == "completed"
    assert entry["result"] == "5"
    assert entry["error"] == nil
    assert Repo.aggregate(Calculation, :count, :id) == 1
  end

  test "a failed job keeps its status and error message" do
    job = job()
    {:ok, _accepted} = Calculations.accept(job)
    {:ok, failed} = Calculations.fail(job.id, "division by zero is not allowed")

    assert failed.status == "failed"
    assert failed.error == "division by zero is not allowed"

    actor = %{subject: "test-user", roles: []}
    {:ok, entry} = Calculations.get(job.id, actor)
    assert entry["status"] == "failed"
    assert entry["error"] == "division by zero is not allowed"
    assert entry["result"] == nil
  end

  test "get/1 returns not_found for an unknown and a malformed id" do
    assert {:error, :not_found} = Calculations.get(Ecto.UUID.generate())
    assert {:error, :not_found} = Calculations.get("not-a-uuid")
  end

  defp job do
    %Job{
      id: Ecto.UUID.generate(),
      left: 2,
      right: 3,
      operator: "+",
      traceparent: nil,
      user_id: "test-user"
    }
  end
end
