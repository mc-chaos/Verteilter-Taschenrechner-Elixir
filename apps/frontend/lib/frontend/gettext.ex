defmodule Frontend.Gettext do
  @moduledoc """
  Translations of the web UI.

  The message catalogues live in `priv/gettext/<locale>/LC_MESSAGES`.
  English is the default locale, German is the second UI language.
  """
  use Gettext.Backend, otp_app: :frontend
end
