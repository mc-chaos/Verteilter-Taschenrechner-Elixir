defmodule Frontend.Gettext do
  @moduledoc """
  Gettext backend for the bilingual web UI.

  English (`en`) is the default locale, German (`de`) is the second product
  language. Catalogs live in `priv/gettext/{en,de}/LC_MESSAGES/default.po`.
  """

  use Gettext.Backend, otp_app: :frontend
end
