defmodule Frontend.ErrorViewTest do
  @moduledoc """
  Regression tests for TASK-56.2: error pages must render instead of masking
  the original error.

  A request that raises must still send a real 500 page (and Phoenix must log
  and re-raise the original exception); an unknown route must send the 404
  page. The pages are plain HTML and must not leak internal error detail.
  """

  use ExUnit.Case, async: false

  import ExUnit.CaptureLog
  import Phoenix.ConnTest
  import Plug.Test, only: [conn: 2]

  @endpoint Frontend.Endpoint

  # A minimal endpoint whose only plug raises. Its render_errors default to
  # Frontend.ErrorView (derived from the "Frontend" namespace), exactly like
  # Frontend.Endpoint, so the test exercises the real error rendering path.
  defmodule RaisingEndpoint do
    @moduledoc false
    use Phoenix.Endpoint, otp_app: :frontend

    plug :boom

    defp boom(_conn, _opts), do: raise("error-view-test-boom")
  end

  setup do
    Application.put_env(:frontend, RaisingEndpoint,
      secret_key_base: String.duplicate("k", 64),
      server: false
    )

    start_supervised!(RaisingEndpoint)
    on_exit(fn -> Application.delete_env(:frontend, RaisingEndpoint) end)

    :ok
  end

  test "a raising request sends the 500 page and keeps the original exception" do
    request = conn(:get, "/raises")

    log =
      capture_log(fn ->
        # Phoenix re-raises the original exception after sending the page;
        # the error page must not swallow it.
        assert_raise RuntimeError, "error-view-test-boom", fn ->
          RaisingEndpoint.call(request, [])
        end
      end)

    assert {500, headers, body} = Plug.Test.sent_resp(request)
    assert {"content-type", "text/html; charset=utf-8"} in headers
    assert body =~ "<h1>500 Internal Server Error</h1>"
    # Plain page: no external assets and no internal error detail.
    refute body =~ "error-view-test-boom"
    refute body =~ "<script"

    # The original exception is logged, not masked by the rendering.
    assert log =~ "Converted error RuntimeError to 500 response"
  end

  test "an unknown route sends the 404 page" do
    body =
      build_conn()
      |> get("/no-such-route")
      |> html_response(404)

    assert body =~ "<h1>404 Not Found</h1>"
    refute body =~ "NoRouteError"
    refute body =~ "<script"
  end
end
