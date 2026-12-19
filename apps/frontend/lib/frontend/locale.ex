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

  @doc "Returns the locale used when neither the query nor the session sets one."
  def default_locale, do: @default_locale

  @doc "Returns the supported UI locales."
  def locales, do: @locales

  @doc false
  def init(opts), do: opts

  @doc """
  Resolves the locale for a request and stores it in the session and assigns.

  `?lang=` wins over the session, and the session wins over the default.
  """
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
