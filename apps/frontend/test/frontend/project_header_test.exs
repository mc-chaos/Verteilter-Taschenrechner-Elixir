defmodule Frontend.ProjectHeaderTest do
  @moduledoc """
  The header shows the project name and the stack, in English and in German,
  and both gettext catalogs carry the labels.
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest

  import Frontend.AuthTestHelper, only: [authenticated_conn: 0]

  @endpoint Frontend.Endpoint

  test "the English page shows the project name and the stack" do
    html = authenticated_conn() |> get("/?lang=en") |> html_response(200)

    assert html =~ ~r/<p class="project-name">/
    assert html =~ "Verteilter Taschenrechner"
    assert html =~ "Project"
    assert html =~ ~r/<p class="project-stack">/
    assert html =~ "Stack"
    assert html =~ "Elixir"
  end

  test "the German page shows the translated labels and the same name and stack" do
    html = authenticated_conn() |> get("/?lang=de") |> html_response(200)

    assert html =~ "Projekt"
    assert html =~ "Technologie"
    assert html =~ "Verteilter Taschenrechner"
    assert html =~ "Elixir"
    refute html =~ ~r/<span class="project-label">Project<\/span>/
    refute html =~ ~r/<span class="project-label">Stack<\/span>/
  end

  test "both gettext catalogs contain the header msgids" do
    for locale <- ~w(en de) do
      po = File.read!(po_file(locale))

      for msgid <- ~w(Project Stack) do
        assert po =~ ~r/^msgid "#{msgid}"$/m,
               "#{locale}/default.po is missing msgid #{inspect(msgid)}"
      end
    end
  end

  defp po_file(locale),
    do: Application.app_dir(:frontend, "priv/gettext/#{locale}/LC_MESSAGES/default.po")
end
