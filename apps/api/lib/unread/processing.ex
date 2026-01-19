defmodule Unread.Processing do
  alias Unread.Processing.{Summarizer, Embedder}

  def summarize(capture, model) do
    Summarizer.summarize(capture, model)
  end

  def generate_embedding(capture) do
    Embedder.generate_embedding(capture.content || "")
  end
end

