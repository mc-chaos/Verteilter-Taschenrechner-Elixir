defmodule Frontend.Session do
  @moduledoc """
  Session plug using the cookie store with runtime options from
  `Frontend.Endpoint.session_options/0`.
  """

  @behaviour Plug

  @impl Plug
  def init(opts), do: opts

  @impl Plug
  def call(conn, _opts) do
    Plug.Session.call(conn, Plug.Session.init(Frontend.Endpoint.session_options()))
  end
end
