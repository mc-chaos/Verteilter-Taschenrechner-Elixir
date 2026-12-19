defmodule Frontend.AuthProxy do
  @moduledoc """
  Reverse proxy for the Rauthy endpoints under `/auth/v1`.

  Rauthy is internal-only; the browser reaches the UI port. This plug
  forwards `/auth/v1/*` to `RAUTHY_INTERNAL_URL`, so discovery,
  authorization, token and end-session all resolve under the single issuer
  URL.

  It is not an open proxy: only the `/auth/v1` prefix is forwarded, the target
  comes from the runtime configuration and hop-by-hop headers are dropped.
  """

  import Plug.Conn
  require Logger

  # RFC 9110, section 7.6.1.
  @hop_by_hop ~w(connection keep-alive proxy-authenticate proxy-authorization
                 te trailer transfer-encoding upgrade)

  @timeout 15_000

  def init(opts), do: opts

  def call(%Plug.Conn{request_path: path} = conn, _opts) do
    if proxied?(path), do: forward(conn), else: conn
  end

  defp proxied?("/auth/v1"), do: true
  defp proxied?("/auth/v1/" <> _), do: true
  defp proxied?(_), do: false

  defp forward(%Plug.Conn{request_path: path} = conn) do
    with {:ok, base} <- internal_url(),
         :ok <- validate_path(path),
         {:ok, method} <- method(conn.method),
         :ok <- ensure_httpc_started(),
         {:ok, body, conn} <- read_request_body(conn) do
      request = request(method, target_url(base, conn), request_headers(conn, base), body, conn)

      case perform(method, request) do
        {:ok, {{_version, status, _reason}, headers, resp_body}} ->
          conn
          |> put_upstream_headers(headers, base)
          |> send_resp(status, resp_body)

        {:error, reason} ->
          Logger.warning("Rauthy proxy request failed: #{inspect(reason)}")
          send_resp(conn, 502, "Bad Gateway")
      end
    else
      {:error, :not_configured} ->
        send_resp(conn, 503, "Service Unavailable")

      {:error, :invalid_path} ->
        send_resp(conn, 400, "Bad Request")

      {:error, :method_not_allowed} ->
        send_resp(conn, 405, "Method Not Allowed")

      {:error, {:httpc, reason}} ->
        Logger.warning("Rauthy proxy could not start its HTTP client: #{inspect(reason)}")
        send_resp(conn, 502, "Bad Gateway")

      {:error, reason} ->
        Logger.warning("Rauthy proxy could not read the request: #{inspect(reason)}")
        send_resp(conn, 400, "Bad Request")
    end
  end

  # Only the fixed Rauthy origin is a target; a path that climbs out of the
  # `/auth/v1` prefix is rejected instead of being resolved upstream.
  defp validate_path(path) do
    if String.contains?(path, ".."), do: {:error, :invalid_path}, else: :ok
  end

  defp internal_url do
    case Application.get_env(:frontend, :rauthy, [])[:internal_url] do
      url when is_binary(url) and url != "" -> {:ok, String.trim_trailing(url, "/")}
      _ -> {:error, :not_configured}
    end
  end

  defp target_url(base, conn) do
    case conn.query_string do
      "" -> base <> conn.request_path
      query -> base <> conn.request_path <> "?" <> query
    end
  end

  defp method("GET"), do: {:ok, :get}
  defp method("HEAD"), do: {:ok, :head}
  defp method("POST"), do: {:ok, :post}
  defp method("PUT"), do: {:ok, :put}
  defp method("PATCH"), do: {:ok, :patch}
  defp method("DELETE"), do: {:ok, :delete}
  defp method("OPTIONS"), do: {:ok, :options}
  defp method(_), do: {:error, :method_not_allowed}

  defp http_options do
    [timeout: @timeout, connect_timeout: 5_000, autoredirect: false]
  end

  # :httpc rejects a request tuple that carries a body for a method without
  # one (`invalid_request`), so GET/HEAD/OPTIONS use the {url, headers} form
  # and only the methods with a payload use the four-element form.
  defp request(method, url, headers, _body, _conn) when method in [:get, :head, :options] do
    {String.to_charlist(url), headers}
  end

  defp request(_method, url, headers, body, conn) do
    content_type = String.to_charlist(header(conn, "content-type") || "")

    {String.to_charlist(url), headers, content_type, body}
  end

  defp perform(method, request) do
    :httpc.request(method, request, http_options(), body_format: :binary)
  rescue
    error -> {:error, Exception.message(error)}
  catch
    kind, reason -> {:error, {kind, reason}}
  end

  # :inets (and :ssl for an https upstream) must run in the VM before :httpc
  # can resolve or connect.
  defp ensure_httpc_started do
    with {:ok, _} <- Application.ensure_all_started(:inets),
         {:ok, _} <- Application.ensure_all_started(:ssl) do
      :ok
    else
      {:error, reason} -> {:error, {:httpc, reason}}
    end
  end

  # The request body is read before Plug.Parsers runs, so the upstream gets
  # the bytes unchanged (form posts of the token endpoint included).
  defp read_request_body(conn, acc \\ []) do
    case Plug.Conn.read_body(conn) do
      {:ok, chunk, conn} -> {:ok, IO.iodata_to_binary(Enum.reverse([chunk | acc])), conn}
      {:more, chunk, conn} -> read_request_body(conn, [chunk | acc])
      {:error, reason} -> {:error, reason}
    end
  end

  defp request_headers(conn, base) do
    upstream = URI.parse(base)

    conn.req_headers
    |> Enum.reject(fn {name, _} -> name in @hop_by_hop or name in ["host", "content-length"] end)
    |> Enum.map(fn {name, value} -> {String.to_charlist(name), String.to_charlist(value)} end)
    |> maybe_put_forwarded(conn, upstream)
  end

  defp maybe_put_forwarded(headers, conn, upstream) do
    host = upstream.authority || upstream.host

    headers
    |> put_header("host", host)
    |> put_header("x-forwarded-host", conn.host)
    |> put_header("x-forwarded-proto", conn.scheme |> to_string())
  end

  defp put_header(headers, name, value) do
    [{String.to_charlist(name), String.to_charlist(to_string(value))} | headers]
  end

  defp header(conn, name) do
    case List.keyfind(conn.req_headers, name, 0) do
      {^name, value} -> value
      nil -> nil
    end
  end

  defp put_upstream_headers(conn, headers, base) do
    headers =
      headers
      |> Enum.map(fn {name, value} -> {String.downcase(to_string(name)), to_string(value)} end)
      |> Enum.reject(fn {name, _} -> name in @hop_by_hop or name == "content-length" end)
      |> Enum.map(fn {name, value} -> {name, rewrite_location(name, value, base)} end)

    %{conn | resp_headers: headers ++ conn.resp_headers}
  end

  # Absolute redirects that name the internal origin are rewritten to the
  # public origin, so the browser never leaves the issuer URL.
  defp rewrite_location("location", value, base) do
    internal = URI.parse(base)
    location = URI.parse(value)
    public = public_origin()

    if location.host == internal.host and location.port == internal.port do
      URI.to_string(%{location | scheme: public.scheme, host: public.host, port: public.port})
    else
      value
    end
  end

  defp rewrite_location(_name, value, _base), do: value

  defp public_origin do
    url = Application.get_env(:frontend, Frontend.Endpoint, [])[:url] || []
    host = Keyword.get(url, :host, "localhost")
    port = Keyword.get(url, :port, 80)
    URI.parse("http://#{host}:#{port}")
  end
end
