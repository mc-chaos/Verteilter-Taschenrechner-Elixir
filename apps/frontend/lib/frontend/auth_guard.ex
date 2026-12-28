defmodule Frontend.AuthGuard do
  @moduledoc """
  Server-side authentication and authorization guards.

  `require_authenticated/2` returns 401 and `require_role/2` returns 403 for
  API requests. `on_mount/4` redirects anonymous LiveView users to
  `/auth/login`. The signed session cookie is the only source of identity.
  """

  @behaviour Plug

  import Plug.Conn

  @doc "Returns the authenticated actor from the session, or `nil`."
  @spec current_actor(Plug.Conn.t()) :: %{subject: String.t(), roles: [String.t()]} | nil
  def current_actor(conn) do
    conn
    |> session_map()
    |> actor_from_session()
  rescue
    _ -> nil
  end

  @doc "Returns true when the connection belongs to an authenticated user."
  @spec authenticated?(Plug.Conn.t()) :: boolean()
  def authenticated?(conn), do: not is_nil(current_actor(conn))

  @doc "Builds an actor from a session map, or returns `nil`."
  @spec actor_from_session(map() | nil) ::
          %{subject: String.t(), roles: [String.t()]} | nil
  def actor_from_session(session) when is_map(session) do
    subject = session["subject"] || session[:subject]

    if is_binary(subject) and subject != "" do
      roles = session["roles"] || session[:roles] || []
      %{subject: subject, roles: normalize_roles(roles)}
    end
  end

  def actor_from_session(_session), do: nil

  @doc "Plug guard requiring an authenticated session; returns 401 otherwise."
  @spec require_authenticated(Plug.Conn.t(), term()) :: Plug.Conn.t()
  def require_authenticated(conn, _opts) do
    case current_actor(conn) do
      nil ->
        conn
        |> unauthorized()
        |> halt()

      actor ->
        assign(conn, :actor, actor)
    end
  end

  @doc "Plug guard requiring one of the given roles; returns 403 otherwise."
  @spec require_role(Plug.Conn.t(), String.t() | atom() | [String.t()]) :: Plug.Conn.t()
  def require_role(conn, role) do
    case current_actor(conn) do
      nil ->
        conn
        |> unauthorized()
        |> halt()

      %{roles: roles} = actor ->
        if role_allowed?(roles, role) do
          assign(conn, :actor, actor)
        else
          conn
          |> forbidden()
          |> halt()
        end
    end
  end

  @doc "LiveView `on_mount` hook: redirects anonymous users to `/auth/login`."
  @spec on_mount(term(), map(), map(), Phoenix.LiveView.Socket.t()) ::
          {:cont, Phoenix.LiveView.Socket.t()} | {:halt, Phoenix.LiveView.Socket.t()}
  def on_mount(:require_authenticated, _params, session, socket) do
    case actor_from_session(session) do
      nil ->
        {:halt, Phoenix.LiveView.redirect(socket, to: "/auth/login")}

      actor ->
        {:cont, Phoenix.Component.assign(socket, :actor, actor)}
    end
  end

  def on_mount({:require_role, role}, _params, session, socket) do
    case actor_from_session(session) do
      nil ->
        {:halt, Phoenix.LiveView.redirect(socket, to: "/auth/login")}

      %{roles: roles} = actor ->
        if role_allowed?(roles, role) do
          {:cont, Phoenix.Component.assign(socket, :actor, actor)}
        else
          {:halt, Phoenix.LiveView.redirect(socket, to: "/auth/login")}
        end
    end
  end

  @impl Plug
  def init(opts), do: opts

  @impl Plug
  def call(conn, :require_authenticated), do: require_authenticated(conn, [])
  def call(conn, {:require_role, role}), do: require_role(conn, role)
  def call(conn, role) when is_binary(role) or is_atom(role), do: require_role(conn, role)

  def call(conn, opts) when is_list(opts) do
    case Keyword.get(opts, :role) do
      nil -> require_authenticated(conn, opts)
      role -> require_role(conn, role)
    end
  end

  @doc "Checks whether the roles list contains the required role."
  @spec role_allowed?([String.t()], String.t() | atom() | [String.t()]) :: boolean()
  def role_allowed?(roles, role) when is_binary(role) or is_atom(role) do
    to_string(role) in roles
  end

  def role_allowed?(roles, required) when is_list(required) do
    Enum.any?(required, fn role -> to_string(role) in roles end)
  end

  def role_allowed?(_roles, _role), do: false

  defp session_map(conn) do
    if conn.private[:plug_session_fetch] do
      get_session(conn)
    else
      conn.private[:plug_session] || %{}
    end
  end

  defp normalize_roles(roles) when is_list(roles) do
    roles
    |> Enum.filter(&is_binary/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp normalize_roles(role) when is_binary(role) and role != "", do: [role]
  defp normalize_roles(_roles), do: []

  defp unauthorized(conn) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(401, Jason.encode!(%{error: "unauthorized"}))
  end

  defp forbidden(conn) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(403, Jason.encode!(%{error: "forbidden"}))
  end
end
