defmodule Frontend.AuthGuard do
  @moduledoc """
  Authentication and authorization guards for the web UI and the JSON API.

  The signed session cookie is the single source of truth (E6): after a
  successful OIDC login `Frontend.AuthController` stores `subject`, `roles`
  and the ID token. Every guard reads those values server-side; the browser
  never decides on its own whether a request is allowed (E5).

  Two entry points exist:

    * `require_authenticated/2` and `require_role/2` are plugs for the router.
    * `on_mount/4` is the LiveView hook used inside a `live_session`.
  """

  import Plug.Conn, only: [get_session: 2, halt: 1, put_status: 2]
  import Phoenix.Controller, only: [json: 2]
  import Phoenix.Component, only: [assign: 2]
  import Phoenix.LiveView, only: [redirect: 2]

  @doc """
  Plug: answers an unauthenticated request with 401 JSON and halts.

  Used by the protected `/api/*` pipeline. Public routes (health, auth, root
  redirect) are not behind it.
  """
  def require_authenticated(conn, _opts) do
    if get_session(conn, "subject") do
      conn
    else
      conn
      |> put_status(:unauthorized)
      |> json(%{error: "authentication required"})
      |> halt()
    end
  end

  @doc """
  Plug: answers a request whose session lacks `role` with 403 JSON and halts.

  Roles come from the verified `roles` claim (E5). No route requires a
  specific role yet; the guard is the server-side hook for when one does.
  """
  def require_role(conn, role) when is_binary(role) do
    if role in roles(conn) do
      conn
    else
      conn
      |> put_status(:forbidden)
      |> json(%{error: "forbidden"})
      |> halt()
    end
  end

  @doc """
  LiveView `on_mount` hook: redirects anonymous users to `/auth/login`.

  For an authenticated user it assigns `subject` and `roles` to the socket,
  so a LiveView can render role-dependent parts without re-reading the
  session. The redirect target is a plain browser route, not a LiveView.
  """
  def on_mount(:require_authenticated, _params, session, socket) do
    case session["subject"] do
      nil ->
        {:halt, redirect(socket, to: "/auth/login")}

      subject ->
        {:cont, assign(socket, subject: subject, roles: session["roles"] || [])}
    end
  end

  defp roles(conn), do: get_session(conn, "roles") || []
end
