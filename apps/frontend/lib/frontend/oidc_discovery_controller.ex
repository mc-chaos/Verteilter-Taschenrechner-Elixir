defmodule Frontend.OidcDiscoveryController do
  @moduledoc """
  Serves the OpenID Connect discovery document to the frontend's own OIDC
  client.

  The frontend container cannot reach the public Rauthy origin, so
  `Frontend.Oidc` points the client at this local endpoint. The document is
  fetched from the internal Rauthy URL and its endpoints are rewritten: server
  calls (token, JWKS, userinfo, revocation) keep the internal URL, browser
  redirects (authorization, end-session) keep the public issuer.

  A missing or unreachable Rauthy configuration answers 503 with the reason in
  the log, not as a bare "Service Unavailable".
  """

  use Phoenix.Controller, formats: [:json]

  alias Frontend.Oidc

  def show(conn, _params) do
    case Oidc.discovery_document() do
      {:ok, document} ->
        json(conn, document)

      {:error, _reason} ->
        conn
        |> put_status(:service_unavailable)
        |> json(%{error: "OIDC discovery is not available"})
    end
  end
end
