defmodule Frontend.BackendClient do
  @moduledoc """
  Client for the backend node over Erlang distribution.

  The frontend and the backend are separate BEAM nodes. This module sends a
  calculation to `Backend.Server` on the backend node with `:rpc.call/5`.

  ## Configuration

    * The backend node name is read from the `BACKEND_NODE` environment
      variable (`name@host`), then from the `:backend_node` key of the
      `:frontend` application environment, and defaults to
      `:"backend@localhost"`.
    * The distribution cookie is the cookie of the running node. The release
      launcher sets it from `RELEASE_COOKIE`; the client never reads or sets
      a cookie itself.

  The default timeout is 4500 ms so the web UI can show an answer or an error
  within the 5 s budget.
  """

  @default_timeout 4_500

  @doc """
  Calculates `left <operator> right` on the backend.

  Operands may be integers or strings (the form sends strings).

  ## Options

    * `:node` - the backend node (default: `backend_node/0`)
    * `:timeout` - the RPC timeout in milliseconds (default: 4500)

  Returns `{:ok, %{id: correlation_id, result: result}}` or
  `{:error, message}`.
  """
  @spec calculate(term(), term(), term(), keyword()) ::
          {:ok, %{id: String.t(), result: String.t()}} | {:error, String.t()}
  def calculate(left, right, operator, opts \\ []) do
    node = Keyword.get(opts, :node, backend_node())
    timeout = Keyword.get(opts, :timeout, @default_timeout)

    case :rpc.call(node, Backend.Server, :calculate, [left, right, operator], timeout) do
      {:ok, result} -> {:ok, result}
      {:error, message} -> {:error, message}
      {:badrpc, reason} -> {:error, "backend unreachable: #{inspect(reason)}"}
      other -> {:error, "unexpected backend answer: #{inspect(other)}"}
    end
  end

  @doc """
  Returns the backend node used by `calculate/4`.
  """
  @spec backend_node() :: node()
  def backend_node do
    (System.get_env("BACKEND_NODE") ||
       Application.get_env(:frontend, :backend_node) ||
       "backend@localhost")
    |> to_node()
  end

  defp to_node(node) when is_atom(node), do: node
  defp to_node(name) when is_binary(name), do: String.to_atom(name)
end
