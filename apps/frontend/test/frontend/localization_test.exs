defmodule Frontend.LocalizationTest do
  @moduledoc """
  UI language of the calculator: English by default, German via `?lang=de`,
  remembered in the session, declared in the html `lang` attribute, and the
  gettext catalogs covering every translated template key.
  """

  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Plug.Conn, only: [get_session: 2]

  import Frontend.AuthTestHelper

  alias Frontend.Locale

  @endpoint Frontend.Endpoint
  @template_files [
    "lib/frontend/live/calculator_live.html.heex",
    "lib/frontend/layouts/root.html.heex"
  ]
  @german %{
    "Distributed Calculator" => "Verteilter Taschenrechner",
    "Language" => "Sprache",
    "Left operand" => "Linker Operand",
    "Operator" => "Operator",
    "Right operand" => "Rechter Operand",
    "Calculate" => "Berechnen",
    "Result" => "Ergebnis",
    "Error" => "Fehler"
  }

  setup do
    on_exit(fn -> Elixir.Gettext.put_locale(Frontend.Gettext, "en") end)
    :ok
  end

  test "the default page is English and declares lang=\"en\"" do
    html = authenticated_conn() |> get("/") |> html_response(200)

    assert html =~ ~r/<html lang="en">/
    refute html =~ ~r/<html lang="de">/
    assert html =~ "Distributed Calculator"
    assert html =~ "Left operand"
    assert html =~ "Right operand"
    assert html =~ "Calculate"
    refute html =~ "Verteilter Taschenrechner"
    refute html =~ "Linker Operand"
    refute html =~ "Berechnen"
  end

  test "?lang=de renders the German labels and declares lang=\"de\"" do
    html = authenticated_conn() |> get("/?lang=de") |> html_response(200)

    assert html =~ ~r/<html lang="de">/
    refute html =~ ~r/<html lang="en">/
    assert html =~ "Verteilter Taschenrechner"
    assert html =~ "Sprache"
    assert html =~ "Linker Operand"
    assert html =~ "Operator"
    assert html =~ "Rechter Operand"
    assert html =~ "Berechnen"
    assert html =~ "Ergebnis"
    refute html =~ "Distributed Calculator"
    refute html =~ "Left operand"
    refute html =~ "Right operand"
    refute html =~ "Calculate"
    refute html =~ "Result:"
  end

  test "the language choice is stored in the session for the following request" do
    conn = authenticated_conn() |> get("/?lang=de")
    assert get_session(conn, "locale") == "de"

    html = conn |> recycle() |> get("/") |> html_response(200)

    assert html =~ ~r/<html lang="de">/
    assert html =~ "Linker Operand"
    refute html =~ "Left operand"
  end

  test "Gettext resolves the German catalog and defaults to English" do
    Elixir.Gettext.put_locale(Frontend.Gettext, "en")
    assert Elixir.Gettext.gettext(Frontend.Gettext, "Calculate") == "Calculate"

    assert Elixir.Gettext.gettext(Frontend.Gettext, "Distributed Calculator") ==
             "Distributed Calculator"

    Elixir.Gettext.put_locale(Frontend.Gettext, "de")

    for {english, german} <- @german do
      assert Elixir.Gettext.gettext(Frontend.Gettext, english) == german
    end
  end

  test "Locale.resolve/2 prefers the query parameter and falls back to session and default" do
    assert Locale.supported_locales() == ["en", "de"]
    assert Locale.default_locale() == "en"
    assert Locale.resolve(%{"lang" => "de"}, nil) == "de"
    assert Locale.resolve(%{}, "de") == "de"
    assert Locale.resolve(%{"lang" => "en"}, "de") == "en"
    assert Locale.resolve(%{"lang" => "fr"}, "de") == "de"
    assert Locale.resolve(%{"lang" => "fr"}, "xx") == "en"
    assert Locale.resolve(nil, "de") == "de"
    assert Locale.resolve(nil, nil) == "en"
    assert Locale.normalize("de") == "de"
    assert Locale.normalize("fr") == "en"
    assert Locale.normalize(nil) == "en"
  end

  test "set_process_locale/1 and put_gettext_locale/2 set the Gettext locale" do
    assert Locale.set_process_locale(%{"locale" => "de"}) == "de"
    assert Elixir.Gettext.get_locale(Frontend.Gettext) == "de"

    assert Locale.set_process_locale(%{locale: "en"}) == "en"
    assert Elixir.Gettext.get_locale(Frontend.Gettext) == "en"

    assert Locale.set_process_locale(nil) == "en"

    Locale.put_gettext_locale(build_conn(), "de")
    assert Elixir.Gettext.get_locale(Frontend.Gettext) == "de"
  end

  test "every translated template key has an English and German catalog entry" do
    german = parse_po(File.read!(po_file("de")))
    english = parse_po(File.read!(po_file("en")))
    keys = template_keys()

    assert Enum.sort(keys) == Enum.sort(Map.keys(@german))

    for key <- keys do
      assert Map.has_key?(english, key), "no English catalog entry for #{inspect(key)}"
      assert Map.has_key?(german, key), "no German catalog entry for #{inspect(key)}"
      assert english[key] == key
      assert german[key] != ""
    end

    assert Map.take(german, Map.keys(@german)) == @german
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
