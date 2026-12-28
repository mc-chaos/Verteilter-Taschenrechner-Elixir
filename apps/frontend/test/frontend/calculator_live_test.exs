defmodule Frontend.CalculatorLiveTest do
  @moduledoc """
  LiveView integration test of the calculator path: the form goes through
  `Frontend.BackendClient` into the real `Backend.Server` and the calc
  service, is persisted in PostgreSQL and published to the Redis stream.
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest

  import Frontend.AuthTestHelper
  import Frontend.BackendTestHelper

  alias Backend.{Calculation, Repo}

  @endpoint Frontend.Endpoint
  @moduletag timeout: 20_000

  setup do
    use_local_backend()
    reset_stores()
    :ok
  end

  test "renders the calculator form for an authenticated user" do
    {:ok, view, _html} = live(authenticated_conn(), "/")

    assert has_element?(view, "form#calculator-form")
    assert has_element?(view, "input#left")
    assert has_element?(view, "select#operator")
    assert has_element?(view, "input#right")
    assert has_element?(view, "button[type='submit']")
  end

  test "submits 2 + 3 through the real backend and shows the result and stores one row" do
    {:ok, view, _html} = live(authenticated_conn(), "/")

    html =
      view
      |> element("form[phx-submit='calculate']")
      |> render_submit(%{"left" => "2", "operator" => "+", "right" => "3"})

    assert html =~ "Result: 5"
    refute html =~ "Error:"
    assert has_element?(view, "#result", "5")

    assert row_count() == 1
    assert [row] = Repo.all(Calculation)
    assert row.left_operand == "2"
    assert row.right_operand == "3"
    assert row.operator == "+"
    assert row.status == "completed"
    assert row.result == "5"
    assert row.error == nil
    assert row.user_id == subject()

    assert %{"correlation_id" => id, "result" => "5"} = stream_entry(row.id)
    assert id == row.id
  end

  test "shows the validation error for an invalid operand and stores nothing" do
    {:ok, view, _html} = live(authenticated_conn(), "/")

    html =
      view
      |> element("form[phx-submit='calculate']")
      |> render_submit(%{"left" => "0", "operator" => "+", "right" => "3"})

    assert html =~ "Error: left must not be zero"
    assert html =~ "Result: </p>"
    assert has_element?(view, "#error", "left must not be zero")
    assert row_count() == 0
    assert stream_entries() == []
  end

  test "shows the division-by-zero error from the backend" do
    {:ok, view, _html} = live(authenticated_conn(), "/")

    html =
      view
      |> element("form[phx-submit='calculate']")
      |> render_submit(%{"left" => "7", "operator" => "/", "right" => "0"})

    assert html =~ "Error: right must not be zero"
    assert has_element?(view, "#error", "right must not be zero")
    assert row_count() == 0
  end

  test "anonymous LiveView mount redirects to /auth/login" do
    assert {:error, {:redirect, %{to: "/auth/login"}}} = live(build_conn(), "/")
  end
end
