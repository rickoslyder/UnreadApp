defmodule Unread.Processing.Summarizer do
  alias Unread.Processing.{AnthropicClient, ConfidenceScorer, QuoteExtractor}

  @low_confidence_threshold 0.7

  def summarize(capture, model) do
    content = capture.content || ""

    case AnthropicClient.summarize(content, model) do
      {:ok, summary} ->
        confidence = ConfidenceScorer.score(summary)

        if confidence < @low_confidence_threshold do
          {:error, :low_confidence, QuoteExtractor.extract_quotes(content)}
        else
          {:ok, %{summary: summary, confidence: confidence}}
        end

      {:error, _} = error ->
        error
    end
  end
end

