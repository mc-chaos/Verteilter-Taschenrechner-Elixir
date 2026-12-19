defmodule Frontend.ApiController do
  @moduledoc """
  HTTP/JSON API of the calculator.

  Results are read from the backend's PostgreSQL store over Erlang
  distribution; the frontend never talks to Redis or the database directly.
  """

  use Phoenix.Controller, formats: [:json]

  alias Frontend.BackendClient

  @doc "POST /api/calculate - validates, accepts and returns the correlation ID."
  def calculate(conn, params) do
    left = params["left"]
    right = params["right"]
    operator = params["operator"]

    with :ok <- BackendClient.validate(left, right, operator),
         {:ok, %{id: id}} <- BackendClient.calculate(left, right, operator, actor(conn)) do
      conn
      |> put_status(:accepted)
      |> json(%{id: id, status: "accepted"})
    else
      {:error, message} -> backend_error(conn, message)
    end
  end

  @doc "GET /api/results/:id - one row from PostgreSQL, or 404."
  def result(conn, %{"id" => id}) do
    case BackendClient.result(id, actor(conn)) do
      {:ok, entry} ->
        json(conn, entry)

      {:error, :not_found} ->
        error(conn, :not_found, "calculation not found")

      {:error, message} ->
        error(conn, :service_unavailable, message)
    end
  end

  @doc "GET /api/history - the last 10 entries of the caller, newest first."
  def history(conn, params) do
    case BackendClient.history(params["id"], actor(conn)) do
      {:ok, entries} -> json(conn, entries)
      {:error, message} -> error(conn, :service_unavailable, message)
    end
  end

  @doc "GET /api/health - liveness of the web node."
  def health(conn, _params) do
    json(conn, %{status: "ok"})
  end

  # Invalid input is a 400; a full pool or an unreachable backend is a 503.
  defp backend_error(conn, message) when is_binary(message) do
    if String.starts_with?(message, ["backend is busy", "backend unreachable", "could not"]) do
      error(conn, :service_unavailable, message)
    else
      error(conn, :bad_request, message)
    end
  end

  defp backend_error(conn, message), do: error(conn, :bad_request, inspect(message))

  # The verified session is the source of truth (E5, E6); the backend scopes
  # reads and stores the owner from it.
  defp actor(conn) do
    %{
      subject: Plug.Conn.get_session(conn, "subject"),
      roles: Plug.Conn.get_session(conn, "roles") || []
    }
  end

  defp error(conn, status, message) do
    conn
    |> put_status(status)
    |> json(%{error: message})
  end
end
