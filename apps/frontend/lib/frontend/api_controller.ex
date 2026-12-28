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

  require Logger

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
          calculate_error(conn, message)
      end
    end)
  end

  @spec result(Plug.Conn.t(), map()) :: Plug.Conn.t()
  def result(conn, %{"id" => id}) do
    with_actor(conn, fn actor ->
      owner = owner_for(actor)

      case BackendClient.result(id, user_id: owner) do
        {:ok, row} ->
          json(conn, row)

        {:error, :not_found} ->
          not_found(conn)

        {:error, message} ->
          result_error(conn, message)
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
      case exclude_id(params) do
        {:ok, exclude_id} ->
          owner = owner_for(actor)
          opts = [user_id: owner, exclude_id: exclude_id, limit: 10]

          case BackendClient.history(opts) do
            {:ok, rows} ->
              json(conn, rows)

            {:error, message} ->
              conn
              |> put_status(503)
              |> json(%{"error" => public_backend_error(message)})
          end

        :error ->
          conn
          |> put_status(:bad_request)
          |> json(%{"error" => "invalid id"})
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

  defp owner_for(%{roles: roles, subject: subject}) do
    if "admin" in roles, do: "", else: subject
  end

  defp not_found(conn) do
    conn
    |> put_status(:not_found)
    |> json(%{"error" => "calculation not found"})
  end

  defp calculate_error(conn, message) do
    cond do
      validation_error?(message) ->
        conn
        |> put_status(:bad_request)
        |> json(%{"error" => message})

      backend_unavailable?(message) ->
        conn
        |> put_status(503)
        |> json(%{"error" => public_backend_error(message)})

      true ->
        log_unexpected_error(message)

        conn
        |> put_status(503)
        |> json(%{"error" => "backend unavailable"})
    end
  end

  defp result_error(conn, message) do
    if backend_unavailable?(message) do
      conn
      |> put_status(503)
      |> json(%{"error" => public_backend_error(message)})
    else
      log_unexpected_error(message)
      not_found(conn)
    end
  end

  defp validation_error?(message) when is_binary(message) do
    String.starts_with?(message, "left must") or
      String.starts_with?(message, "right must") or
      String.starts_with?(message, "operator must")
  end

  defp validation_error?(_message), do: false

  defp public_backend_error(message) when is_binary(message) do
    cond do
      String.starts_with?(message, "backend is busy") ->
        "backend is busy, try again later"

      String.starts_with?(message, "backend unreachable") ->
        "backend unreachable"

      true ->
        "backend unavailable"
    end
  end

  defp public_backend_error(_message), do: "backend unavailable"

  defp log_unexpected_error(message) do
    Logger.warning(
      "Backend request failed: #{format_log_message(message)}",
      trace_id: Frontend.Trace.current_trace_id()
    )
  end

  defp format_log_message(message) when is_binary(message), do: message
  defp format_log_message(message), do: inspect(message)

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

  defp exclude_id(params) do
    case param(params, "id") do
      nil -> {:ok, ""}
      value when is_binary(value) -> {:ok, value}
      _other -> :error
    end
  end

  defp text(value) when is_binary(value), do: value
  defp text(value) when is_integer(value), do: Integer.to_string(value)
  defp text(value) when is_float(value), do: Float.to_string(value)
  defp text(_value), do: ""

  defp map_value(map, key) when is_map(map) do
    Map.get(map, key) || Map.get(map, to_string(key))
  end

  defp map_value(_value, _key), do: nil
end
