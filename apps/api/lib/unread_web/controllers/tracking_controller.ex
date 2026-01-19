defmodule UnreadWeb.TrackingController do
  use UnreadWeb, :controller

  alias Unread.Digests
  alias Unread.Digests.Tracking
  alias Unread.Analytics

  def open(conn, %{"token" => token}) do
    with {:ok, digest_id} <- Tracking.verify_open_token(token),
         digest <- Digests.get_digest!(digest_id),
         {:ok, _} <- Digests.mark_opened(digest) do
      Analytics.track("digest_opened", digest.user_id, %{
        digest_id: digest.id
      })
      conn
      |> put_resp_content_type("image/gif")
      |> send_resp(200, transparent_gif())
    else
      _ ->
        conn
        |> put_resp_content_type("image/gif")
        |> send_resp(200, transparent_gif())
    end
  end

  def click(conn, %{"token" => token, "url" => url}) do
    with {:ok, %{digest_id: digest_id, capture_id: capture_id}} <- Tracking.verify_click_token(token),
         digest <- Digests.get_digest!(digest_id),
         {:ok, _} <- Digests.record_click(digest, capture_id) do
      Analytics.track("digest_link_clicked", digest.user_id, %{
        digest_id: digest.id,
        capture_id: capture_id
      })
      redirect(conn, external: url)
    else
      _ -> redirect(conn, external: url)
    end
  end

  defp transparent_gif do
    Base.decode64!("R0lGODlhAQABAIAAAAAAAP///ywAAAAAAQABAAACAUwAOw==")
  end
end

