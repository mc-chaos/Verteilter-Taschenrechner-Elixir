defmodule Frontend.LocalizationTest do
  @moduledoc """
  UI language of the calculator: English by default, German via `?lang=de`,
  remembered in the session, declared in the html `lang` attribute.
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Plug.Conn, only: [get_session: 2]

  import Frontend.AuthTestHelper, only: [authenticated_conn: 0]

  @endpoint Frontend.Endpoint

  @template_files [
    "lib/frontend/live/calculator_live.ex",
    "lib/frontend/layouts.ex"
  ]

  test "the default page is English and declares lang=\"en\"" do
    html = authenticated_conn() |> get("/") |> html_response(200)

    assert html =~ ~r/<html lang="en">/
    refute html =~ ~r/<html lang="de">/
    assert html =~ "Left operand"
    assert html =~ "Calculate"
    refute html =~ "Linker Operand"
    refute html =~ "Berechnen"
  end

  test "?lang=de renders the German labels and declares lang=\"de\"" do
    html = authenticated_conn() |> get("/?lang=de") |> html_response(200)

    assert html =~ ~r/<html lang="de">/
    refute html =~ ~r/<html lang="en">/
    assert html =~ "Linker Operand"
    assert html =~ "Berechnen"
    refute html =~ "Left operand"
    refute html =~ "Calculate"
  end

  test "the language choice is kept in the session for the following request" do
    conn = get(authenticated_conn(), "/?lang=de")
    assert get_session(conn, "locale") == "de"

    html = conn |> recycle() |> get("/") |> html_response(200)

    assert html =~ ~r/<html lang="de">/
    assert html =~ "Linker Operand"
  end

  test "every translated key used in the templates has a German translation" do
    german = parse_po(File.read!(po_file("de")))

    keys = template_keys()

    assert keys != []

    for key <- keys do
      assert Map.has_key?(german, key),
             "no German catalog entry for #{inspect(key)}"

      assert german[key] != "",
             "empty German translation for #{inspect(key)}"
    end
  end

  defp po_file(locale),
    do: Application.app_dir(:frontend, "priv/gettext/#{locale}/LC_MESSAGES/default.po")

  defp template_keys do
    for file <- @template_files,
        source = File.read!(Path.expand("../../#{file}", __DIR__)),
        [_, key] <- Regex.scan(~r/gettext\("([^"]+)"\)/, source),
        uniq: true,
        do: key
  end

  defp parse_po(po) do
    po
    |> String.split(~r/\n\s*\n/)
    |> Enum.flat_map(fn block ->
      with [_, msgid] <- Regex.run(~r/^msgid "(.*)"$/m, block),
           [_, msgstr] <- Regex.run(~r/^msgstr "(.*)"$/m, block),
           true <- msgid != "" do
        [{msgid, msgstr}]
      else
        _ -> []
      end
    end)
    |> Map.new()
  end
end
