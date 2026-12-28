defmodule Frontend.Locale do
  @moduledoc """
  Resolves the UI locale for a request.

  `?lang=en` or `?lang=de` wins, then the value stored in the session, then
  the default `"en"`. The resolved locale is stored in the session, assigned
  to the connection and set as the Gettext locale for the request.
  """

  @behaviour Plug

  import Plug.Conn
  alias Frontend.Gettext, as: Backend

  @locales ["en", "de"]
  @default "en"

  @doc "Supported UI locales."
  @spec supported_locales() :: [String.t()]
  def supported_locales, do: @locales

  @doc "Default UI locale."
  @spec default_locale() :: String.t()
  def default_locale, do: @default

  @impl Plug
  def init(opts), do: opts

  @impl Plug
  def call(conn, _opts) do
    conn = fetch_query_params(conn)
    locale = resolve(conn.query_params, get_session(conn, "locale"))

    conn
    |> put_session("locale", locale)
    |> assign(:locale, locale)
    |> put_gettext_locale(locale)
  end

  @doc """
  Resolves a locale from query parameters and the session value.

  Only `"en"` and `"de"` are accepted; everything else falls back to the
  default.
  """
  @spec resolve(map() | keyword() | nil, String.t() | nil) :: String.t()
  def resolve(params \\ %{}, session_locale \\ nil)

  def resolve(params, session_locale) when is_map(params) do
    resolve_param(params["lang"] || params[:lang], session_locale)
  end

  def resolve(params, session_locale) when is_list(params) do
    resolve(Map.new(params), session_locale)
  end

  def resolve(_params, session_locale), do: normalize(session_locale)

  @doc "Returns a supported locale or the default."
  @spec normalize(term()) :: String.t()
  def normalize(locale) when locale in @locales, do: locale
  def normalize(_locale), do: @default

  @doc "Sets the Gettext locale for the current process."
  @spec put_gettext_locale(Plug.Conn.t(), String.t()) :: Plug.Conn.t()
  def put_gettext_locale(conn, locale \\ nil) do
    locale = normalize(locale || conn.assigns[:locale])
    Gettext.put_locale(Backend, locale)
    conn
  end

  @doc "Sets the Gettext locale for the current process from a session map."
  @spec set_process_locale(map() | nil) :: String.t()
  def set_process_locale(session) when is_map(session) do
    locale = normalize(session["locale"] || session[:locale])
    Gettext.put_locale(Backend, locale)
    locale
  end

  def set_process_locale(_session) do
    Gettext.put_locale(Backend, @default)
    @default
  end

  defp resolve_param(param, session_locale) do
    cond do
      param in @locales -> param
      session_locale in @locales -> session_locale
      true -> normalize(param)
    end
  end
end
