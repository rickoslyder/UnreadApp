defmodule Unread.Mailer.DigestEmail do
  alias Unread.Digests.Digest
  alias Unread.Mailer
  alias Unread.Mailer.EmailRenderer
  alias Unread.Repo

  def deliver(%Digest{} = digest) do
    digest = Repo.preload(digest, [:user, :top_story])
    user = digest.user

    html = EmailRenderer.render_digest!(render_payload(digest))

    Mailer.send_email(%{
      to: user.email,
      subject: headline(),
      html: html
    })
  end

  defp render_payload(digest) do
    top_story = digest.top_story

    %{
      date: Date.to_iso8601(Date.utc_today()),
      headline: headline(),
      topStory: %{
        title: top_story && top_story.title,
        summary: top_story && top_story.summary,
        sourceUrl: top_story && top_story.url
      },
      groups:
        Enum.map(digest.groups || [], fn %{"name" => name, "items" => items} ->
          %{
            name: name,
            items:
              Enum.map(items, fn item ->
                %{
                  title: item["title"],
                  summary: item["summary"],
                  sourceUrl: click_url(digest, item["capture_id"], item["source_url"])
                }
              end)
          }
        end),
      timeSavedMinutes: digest.time_saved_minutes || 0,
      trackingPixelUrl: open_url(digest)
    }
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

