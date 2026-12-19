defmodule Frontend.CalculatorLive do
  @moduledoc """
  Calculator form: two operands, one operator, and the result or error.

  The submit handler calls `Frontend.BackendClient` and therefore the backend
  node. Invalid input is answered with the backend's validation message and
  nothing is stored. The UI language comes from the session (see
  `Frontend.Locale`) and defaults to English.
  """
  use Phoenix.LiveView
  use Gettext, backend: Frontend.Gettext

  alias Frontend.BackendClient

  @operators ["+", "-", "*", "/"]

  @doc false
  @impl true
  def mount(_params, session, socket) do
    trace_id = session["trace_id"] || Frontend.Trace.current_trace_id()
    locale = session["locale"] || Frontend.Locale.default_locale()
    Gettext.put_locale(Frontend.Gettext, locale)

    {:ok,
     assign(socket,
       trace_id: trace_id,
       locale: locale,
       operators: @operators,
       left: "",
       right: "",
       operator: "+",
       result: nil,
       error: nil
     )}
  end

  @doc false
  @impl true
  def handle_event("calculate", params, socket) do
    left = params["left"] || ""
    right = params["right"] || ""
    operator = params["operator"] || "+"

    socket = assign(socket, left: left, right: right, operator: operator)

    actor = %{subject: socket.assigns[:subject], roles: socket.assigns[:roles] || []}

    case BackendClient.calculate(left, right, operator, actor) do
      {:ok, %{result: result}} ->
        {:noreply, assign(socket, result: result, error: nil)}

      {:error, message} ->
        {:noreply, assign(socket, result: nil, error: message)}
    end
  end

  @doc false
  @impl true
  def render(assigns) do
    ~H"""
    <main>
      <h1>{gettext("Distributed Calculator")}</h1>

      <form phx-submit="calculate">
        <label>
          {gettext("Left operand")}
          <input type="text" name="left" value={@left} inputmode="numeric" />
        </label>

        <label>
          {gettext("Operator")}
          <select name="operator">
            <option :for={op <- @operators} value={op} selected={op == @operator}>
              {op}
            </option>
          </select>
        </label>

        <label>
          {gettext("Right operand")}
          <input type="text" name="right" value={@right} inputmode="numeric" />
        </label>

        <button type="submit">{gettext("Calculate")}</button>
      </form>

      <p :if={@result} id="result">
        {gettext("Result: %{result}", result: @result)}
      </p>
      <p :if={@error} id="error" class="error">
        {gettext("Error: %{message}", message: @error)}
      </p>
    </main>
    """
  end
end
