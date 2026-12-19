defmodule Frontend.Locale do
  @moduledoc """
  Resolves the UI language of a request.

  `?lang=de` and `?lang=en` switch the language and are remembered in the
  session; without the parameter the session value applies. The default is
  English. The resolved locale is assigned to the connection and set for the
  current Gettext process.
  """
  import Plug.Conn

  @default_locale "en"
  @locales ~w(en de)

  def default_locale, do: @default_locale

  def locales, do: @locales

  def init(opts), do: opts

  def call(conn, _opts) do
    locale =
      case conn.query_params["lang"] do
        lang when lang in @locales -> lang
        _ -> get_session(conn, "locale") || @default_locale
      end

    Gettext.put_locale(Frontend.Gettext, locale)

    conn
    |> put_session("locale", locale)
    |> assign(:locale, locale)
  end
end
