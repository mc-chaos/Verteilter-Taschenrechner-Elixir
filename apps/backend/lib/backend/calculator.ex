defmodule Backend.Calculator do
  @moduledoc """
  Dispatches a validated job to the `calc_*` node for its operator.

  Each operator runs on its own node: `calc_add`, `calc_sub`, `calc_mul` and
  `calc_div`. The node name is read at runtime from the `:calc_nodes`
  application environment (a map of operator to node) or from the environment
  variables `CALC_ADD_NODE`, `CALC_SUB_NODE`, `CALC_MUL_NODE` and
  `CALC_DIV_NODE`.

  Without a configured node the matching `calc_*` application is called in
  the local node. That keeps unit tests and single-node development working
  without Erlang distribution.

  An unreachable node is answered with an error tuple, never with a crash.
  """

  @rpc_timeout 4_500

  @operations %{
    "+" => {CalcAdd, :add, "CALC_ADD_NODE"},
    "-" => {CalcSub, :subtract, "CALC_SUB_NODE"},
    "*" => {CalcMul, :multiply, "CALC_MUL_NODE"},
    "/" => {CalcDiv, :divide, "CALC_DIV_NODE"}
  }

  @doc """
  Calculates `left <operator> right` for a validated operator.
  """
  @spec dispatch(String.t(), integer(), integer()) ::
          {:ok, integer()} | {:error, String.t()}
  def dispatch(operator, left, right) do
    case Map.fetch(@operations, operator) do
      {:ok, {module, function, env}} ->
        call(module, target_node(operator, env), function, [left, right])

      :error ->
        {:error, "unsupported operator: #{operator}"}
    end
  end

  defp call(module, :local, function, args) do
    {:ok, apply(module, function, args)}
  rescue
    error -> {:error, Exception.message(error)}
  end

  defp call(module, node, function, args) do
    try do
      case :rpc.call(node, module, function, args, @rpc_timeout) do
        {:badrpc, reason} ->
          {:error, "calc node #{node} unreachable: #{inspect(reason)}"}

        result when is_integer(result) ->
          {:ok, result}

        other ->
          {:error, "calc node #{node} returned an unexpected result: #{inspect(other)}"}
      end
    rescue
      error -> {:error, "calc node #{node} failed: #{Exception.message(error)}"}
    catch
      kind, reason -> {:error, "calc node #{node} failed: #{inspect({kind, reason})}"}
    end
  end

  defp target_node(operator, env) do
    configured =
      Map.get(Application.get_env(:backend, :calc_nodes, %{}), operator) ||
        System.get_env(env)

    case configured do
      nil -> :local
      "" -> :local
      :local -> :local
      node when is_atom(node) -> node_or_local(node)
      node when is_binary(node) -> node |> String.to_atom() |> node_or_local()
    end
  end

  # A configured name that is this node is served locally.
  defp node_or_local(node), do: if(node == node(), do: :local, else: node)
end
