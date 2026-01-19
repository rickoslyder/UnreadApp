defmodule Unread.Mailer.DigestEmail do
  alias Unread.Mailer
  alias Unread.Digests.Digest
  alias Unread.Repo

  def deliver(%Digest{} = digest) do
    digest = Repo.preload(digest, [:user, :top_story])
    user = digest.user
    payload = digest_payload(digest)

    Mailer.send_email(%{
      to: user.email,
      subject: payload.subject,
      html: payload.html
    })
  end

  defp digest_payload(digest) do
    top_story = digest.top_story
    groups = digest.groups || []

    html =
      """
      <html>
      <body style="background:#0b0b0b;color:#fff;font-family:system-ui;padding:24px;">
        <h1>Unread</h1>
        <p>#{Date.utc_today()}</p>
        <h2>#{headline()}</h2>
        <div style="border:1px solid #262626;border-radius:8px;padding:12px;">
          <h3>Top story</h3>
          <p><strong>#{top_story && top_story.title}</strong></p>
          <p>#{top_story && top_story.summary}</p>
        </div>
        #{groups_html(groups, digest)}
        #{tracking_pixel(digest)}
      </body>
      </html>
      """

    %{subject: headline(), html: html}
  end

  defp groups_html(groups, digest) do
    Enum.map_join(groups, "\n", fn %{"name" => name, "items" => items} ->
      items_html =
        Enum.map_join(items, "", fn item ->
          """
          <p>• <strong>#{item["title"]}</strong><br/>#{item["summary"]}<br/>
          <a href="#{click_url(digest, item["capture_id"], item["source_url"])}">Read original →</a></p>
          """
        end)

      "<h3>#{name}</h3>\n#{items_html}"
    end)
  end

  defp tracking_pixel(digest) do
    "<img src=\"#{open_url(digest)}\" width=\"1\" height=\"1\" alt=\"\" />"
  end

  defp open_url(digest) do
    token = Unread.Digests.Tracking.sign_open_token(digest.id)
    "#{base_url()}/t/o/#{token}"
  end

  defp click_url(digest, capture_id, source_url) do
    token = Unread.Digests.Tracking.sign_click_token(digest.id, capture_id)
    encoded = URI.encode_www_form(source_url)
    "#{base_url()}/t/c/#{token}?url=#{encoded}"
  end

  defp base_url do
    Application.get_env(:unread, UnreadWeb.Endpoint)[:url][:host]
    |> case do
      nil -> "https://app.tryunread.com"
      host -> "https://#{host}"
    end
  end

  defp headline do
    "Here's what you didn't read yesterday."
  end
end

