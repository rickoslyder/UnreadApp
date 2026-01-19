defmodule UnreadWeb.BodyReader do
  def read_body(conn, opts) do
    case Plug.Conn.read_body(conn, opts) do
      {:ok, body, conn} ->
        {:ok, body, Plug.Conn.assign(conn, :raw_body, concat_body(conn, body))}

      {:more, body, conn} ->
        {:more, body, Plug.Conn.assign(conn, :raw_body, concat_body(conn, body))}

      other ->
        other
    end
  end

  defp concat_body(conn, body) do
    existing = conn.assigns[:raw_body] || ""
    existing <> body
  end
end

