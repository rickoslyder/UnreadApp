defmodule UnreadWeb.API.DigestController do
  use UnreadWeb, :controller

  alias Unread.Digests

  def today(conn, _params) do
    user = conn.assigns.current_user
    digest = Digests.list_digests(user.id) |> List.first()

    if digest do
      json(conn, digest)
    else
      conn
      |> put_status(:not_found)
      |> json(%{error: "no_digest"})
    end
  end

  def index(conn, _params) do
    user = conn.assigns.current_user
    digests = Digests.list_digests(user.id)
    json(conn, digests)
  end
end

