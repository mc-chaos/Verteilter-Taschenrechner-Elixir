defmodule Frontend.CalculatorLive do
  @moduledoc """
  Calculator LiveView: two integer operands, one operator and the result or
  error. The form submits `phx-submit="calculate"` and calls the backend over
  `Frontend.BackendClient` synchronously (ADR-0009).
  """

  use Phoenix.LiveView, layout: {Frontend.Layouts, :app}
  use Gettext, backend: Frontend.Gettext

  alias Frontend.{AuthGuard, BackendClient, Locale}

  @impl true
  def mount(_params, session, socket) do
    locale = Locale.set_process_locale(session)
    trace_id = session["trace_id"] || session[:trace_id] || connect_trace_id(socket)
    actor = socket.assigns[:actor] || AuthGuard.actor_from_session(session)

    socket =
      assign(socket,
        locale: locale,
        trace_id: trace_id || Frontend.Trace.new_trace_id(),
        actor: actor,
        left: "",
        right: "",
        operator: "+",
        result: nil,
        error: nil
      )

    {:ok, socket}
  end

  @impl true
  def handle_event("calculate", params, socket) do
    locale = Locale.set_process_locale(%{"locale" => socket.assigns.locale})
    left = text(params["left"])
    right = text(params["right"])
    operator = text(params["operator"])

    socket =
      socket
      |> assign(
        locale: locale,
        left: left,
        right: right,
        operator: operator,
        result: nil,
        error: nil
      )

    user_id = actor_subject(socket)
    opts = [user_id: user_id]

    case BackendClient.calculate(left, right, operator, opts) do
      {:ok, %{result: result}} ->
        {:noreply, assign(socket, result: result, error: nil)}

      {:error, message} ->
        {:noreply, assign(socket, result: nil, error: message)}
    end
  end

  defp actor_subject(socket) do
    case socket.assigns[:actor] do
      %{subject: subject} when is_binary(subject) -> subject
      _ -> ""
    end
  end

  defp connect_trace_id(socket) do
    case Phoenix.LiveView.get_connect_params(socket) do
      %{"trace_id" => trace_id} when is_binary(trace_id) -> trace_id
      _ -> nil
    end
  rescue
    _ -> nil
  catch
    _, _ -> nil
  end

  defp text(value) when is_binary(value), do: value
  defp text(value) when is_integer(value), do: Integer.to_string(value)
  defp text(value) when is_float(value), do: Float.to_string(value)
  defp text(_value), do: ""
end
