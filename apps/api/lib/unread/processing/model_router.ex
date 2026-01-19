defmodule Unread.Processing.ModelRouter do
  @sonnet "claude-sonnet-4-5-20250929"
  @opus "claude-opus-4-5-20251101"

  def select_model(capture) do
    cond do
      capture.content_type == "code" -> {:ok, @opus}
      is_integer(capture.word_count) and capture.word_count > 5_000 -> {:ok, @opus}
      true -> {:ok, @sonnet}
    end
  end
end

