defmodule UnreadWeb.API.CaptureJSON do
  alias Unread.Captures.Capture

  def created(%{capture: capture}) do
    %{
      id: capture.id,
      status: "queued",
      message: "We'll read this tonight.",
      estimated_processing: "2 minutes"
    }
  end

  def resurfaced(%{capture: capture, duplicate: duplicate}) do
    %{
      id: capture.id,
      status: "resurfaced",
      message: "You saved this before. Moved to top of your queue.",
      duplicate: duplicate_payload(duplicate)
    }
  end

  def similar(%{capture: capture, duplicate: duplicate}) do
    %{
      id: capture.id,
      status: "similar",
      message: "This looks similar to something you saved. We'll link them.",
      duplicate: duplicate_payload(duplicate)
    }
  end

  def index(%{captures: captures, page: page, per_page: per_page}) do
    %{
      data: Enum.map(captures, &capture/1),
      meta: %{
        page: page,
        per_page: per_page,
        total: length(captures)
      }
    }
  end

  def show(%{capture: capture}), do: capture(capture)

  defp capture(%Capture{} = capture) do
    %{
      id: capture.id,
      url: capture.url,
      title: capture.title,
      summary: capture.summary,
      summary_confidence: capture.summary_confidence,
      content_type: capture.content_type,
      tags: Enum.map(capture.tags || [], & &1.name),
      processed_at: capture.processed_at,
      created_at: capture.inserted_at
    }
  end

  defp duplicate_payload(%{original: original}) do
    %{
      original_id: original.id,
      saved_at: original.inserted_at
    }
  end
end

