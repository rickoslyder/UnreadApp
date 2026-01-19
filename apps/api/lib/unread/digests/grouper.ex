defmodule Unread.Digests.Grouper do
  alias Unread.Captures.Capture

  def group_captures(captures) do
    captures
    |> Enum.group_by(&category_name/1)
    |> Enum.map(fn {name, items} ->
      %{name: name, items: Enum.map(items, &item_payload/1)}
    end)
  end

  def top_story(captures) do
    Enum.max_by(captures, &(&1.summary_confidence || 0.0), fn -> nil end)
  end

  defp category_name(%Capture{category: nil, content_type: "code"}), do: "Engineering"
  defp category_name(%Capture{category: nil, content_type: "thread"}), do: "Threads"
  defp category_name(%Capture{category: nil}), do: "Highlights"
  defp category_name(%Capture{category: category}), do: category

  defp item_payload(%Capture{} = capture) do
    %{
      capture_id: capture.id,
      title: capture.title || "Untitled",
      summary: capture.summary || Enum.join(capture.key_quotes || [], " "),
      source_url: capture.url
    }
  end
end

