defmodule Frontend.CalculatorLive do
  @moduledoc """
  Calculator form: two operands, one operator, and the result or error.

  The submit handler calls `Frontend.BackendClient` and therefore the backend
  node. Invalid input is answered with the backend's validation message and
  nothing is stored.
  """
  use Phoenix.LiveView

  alias Frontend.BackendClient

  @operators ["+", "-", "*", "/"]

  @impl true
  def mount(_params, session, socket) do
    trace_id = session["trace_id"] || Frontend.Trace.current_trace_id()

    {:ok,
     assign(socket,
       trace_id: trace_id,
       operators: @operators,
       left: "",
       right: "",
       operator: "+",
       result: nil,
       error: nil
     )}
  end

  @impl true
  def handle_event("calculate", params, socket) do
    left = params["left"] || ""
    right = params["right"] || ""
    operator = params["operator"] || "+"

    socket = assign(socket, left: left, right: right, operator: operator)

    case BackendClient.calculate(left, right, operator) do
      {:ok, %{result: result}} ->
        {:noreply, assign(socket, result: result, error: nil)}

      {:error, message} ->
        {:noreply, assign(socket, result: nil, error: message)}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <main>
      <h1>Distributed Calculator</h1>

      <form phx-submit="calculate">
        <label>
          Left operand
          <input type="text" name="left" value={@left} inputmode="numeric" />
        </label>

        <label>
          Operator
          <select name="operator">
            <option :for={op <- @operators} value={op} selected={op == @operator}>
              {op}
            </option>
          </select>
        </label>

        <label>
          Right operand
          <input type="text" name="right" value={@right} inputmode="numeric" />
        </label>

        <button type="submit">Calculate</button>
      </form>

      <p :if={@result} id="result">Result: {@result}</p>
      <p :if={@error} id="error" class="error">Error: {@error}</p>
    </main>
    """
  end
end
