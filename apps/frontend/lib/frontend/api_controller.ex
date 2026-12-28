defmodule Frontend.ApiController do
  @moduledoc """
  JSON API for the frontend: submit a calculation, fetch a result, fetch the
  recent history and report health.

  `POST /api/calculate` returns 202 with the correlation ID and status
  `"accepted"`; backend validation errors map to 400, while `"backend is
  busy"`, `"backend unreachable"` and `"could not"` map to 503. The result
  and list endpoints read through `Frontend.BackendClient`.
  """

  use Phoenix.Controller, formats: [:json]

  alias Frontend.{AuthGuard, BackendClient}

  @spec health(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def health(conn, _params) do
    json(conn, %{"status" => "ok"})
  end

  @spec calculate(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def calculate(conn, params) do
    with_actor(conn, fn actor ->
      left = operand(param(params, "left"))
      right = operand(param(params, "right"))
      operator = text(operator_param(params))

      opts = [user_id: actor.subject]

      case BackendClient.calculate(left, right, operator, opts) do
        {:ok, result} ->
          id = map_value(result, :id) || map_value(result, "id") || Frontend.UUID.generate()

          conn
          |> put_status(:accepted)
          |> json(%{"id" => id, "status" => "accepted"})

        {:error, message} ->
          conn
          |> put_status(error_status(message))
          |> json(%{"error" => message})
      end
    end)
  end

  @spec result(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def result(conn, %{"id" => id}) do
    with_actor(conn, fn actor ->
      case BackendClient.result(id, user_id: actor.subject) do
        {:ok, row} ->
          json(conn, row)

        {:error, :not_found} ->
          conn
          |> put_status(:not_found)
          |> json(%{"error" => "calculation not found"})

        {:error, message} ->
          status = if backend_unavailable?(message), do: 503, else: 404

          conn
          |> put_status(status)
          |> json(%{"error" => message})
      end
    end)
  end

  def result(conn, _params) do
    conn
    |> put_status(:not_found)
    |> json(%{"error" => "calculation not found"})
  end

  @spec history(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def history(conn, params) do
    with_actor(conn, fn actor ->
      owner = history_owner(actor)
      exclude_id = param(params, "id") || ""

      opts = [user_id: owner, exclude_id: exclude_id, limit: 10]

      case BackendClient.history(opts) do
        {:ok, rows} ->
          json(conn, rows)

        {:error, message} ->
          conn
          |> put_status(503)
          |> json(%{"error" => message})
      end
    end)
  end

  defp with_actor(conn, fun) do
    case conn.assigns[:actor] || AuthGuard.current_actor(conn) do
      nil ->
        conn
        |> put_status(:unauthorized)
        |> json(%{"error" => "unauthorized"})

      actor ->
        fun.(actor)
    end
  end

  defp history_owner(%{roles: roles, subject: subject}) do
    if "admin" in roles, do: "", else: subject
  end

  defp error_status(message) do
    if backend_unavailable?(message), do: 503, else: 400
  end

  defp backend_unavailable?(message) when is_binary(message) do
    String.starts_with?(message, "backend is busy") or
      String.starts_with?(message, "backend unreachable") or
      String.starts_with?(message, "could not")
  end

  defp backend_unavailable?(_message), do: false

  defp param(params, key) when is_map(params) do
    case Map.fetch(params, key) do
      {:ok, value} ->
        value

      :error ->
        Map.get(params, String.to_atom(key))
    end
  end

  defp param(_params, _key), do: nil

  defp operator_param(params) do
    param(params, "operator") || param(params, "op")
  end

  defp operand(value) when is_binary(value), do: value
  defp operand(value) when is_integer(value), do: Integer.to_string(value)
  defp operand(_value), do: ""

  defp text(value) when is_binary(value), do: value
  defp text(nil), do: ""
  defp text(value), do: to_string(value)

  defp map_value(map, key) when is_map(map) do
    Map.get(map, key) || Map.get(map, to_string(key))
  end

  defp map_value(_value, _key), do: nil
end
