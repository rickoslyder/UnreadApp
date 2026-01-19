defmodule UnreadWeb.API.CaptureController do
  use UnreadWeb, :controller

  alias Unread.Captures
  alias Unread.Captures.UrlCanonicalizer
  alias Unread.Analytics

  action_fallback UnreadWeb.FallbackController

  def create(conn, params) do
    user = conn.assigns.current_user
    url = params["url"]
    canonical_url = UrlCanonicalizer.canonicalize(url)
    content = params["content"]

    with {:ok, duplicate} <- Captures.check_duplicate(user.id, canonical_url, content) do
      case duplicate.type do
        :new ->
          attrs =
            %{
              url: url,
              canonical_url: canonical_url,
              title: params["title"],
              content: content,
              content_type: params["content_type"] || "article",
              tags: params["tags"] || [],
              urgent: params["urgent"] || false,
              favicon_url: params["favicon"]
            }

          with {:ok, capture} <- Captures.create_capture(user, attrs) do
            Analytics.track("capture_created", user.id, %{
              content_type: capture.content_type,
              source: "extension"
            })

            conn
            |> put_status(:created)
            |> render(:created, capture: capture)
          end

        :url_match ->
          {:ok, capture} = Captures.resurface_capture(duplicate.original)
          Analytics.track("capture_resurfaced", user.id, %{
            original_id: duplicate.original.id
          })
          render(conn, :resurfaced, capture: capture, duplicate: duplicate)

        :content_match ->
          {:ok, capture} = Captures.resurface_capture(duplicate.original)
          Analytics.track("capture_resurfaced", user.id, %{
            original_id: duplicate.original.id
          })
          render(conn, :similar, capture: capture, duplicate: duplicate)
      end
    end
  end

  def index(conn, params) do
    user = conn.assigns.current_user
    page = params["page"] |> parse_int(1)
    per_page = params["per_page"] |> parse_int(20)

    captures = Captures.list_captures(user.id, page: page, per_page: per_page)

    render(conn, :index, captures: captures, page: page, per_page: per_page)
  end

  def show(conn, %{"id" => id}) do
    user = conn.assigns.current_user
    capture = Captures.get_capture_for_user!(user.id, id)
    render(conn, :show, capture: capture)
  end

  def archive(conn, %{"id" => id}) do
    user = conn.assigns.current_user
    capture = Captures.get_capture_for_user!(user.id, id)
    {:ok, updated} = Captures.archive_capture(capture)
    Analytics.track("capture_archived", user.id, %{capture_id: capture.id, source: "api"})
    render(conn, :show, capture: updated)
  end

  def delete(conn, %{"id" => id}) do
    user = conn.assigns.current_user
    capture = Captures.get_capture_for_user!(user.id, id)
    {:ok, _} = Captures.delete_capture(capture)
    send_resp(conn, :no_content, "")
  end

  defp parse_int(nil, default), do: default

  defp parse_int(value, default) do
    case Integer.parse(to_string(value)) do
      {int, _} -> int
      :error -> default
    end
  end
end

