defmodule Unread.Processing.ConfidenceScorer do
  def score(summary) when is_binary(summary) do
    length = String.length(summary)

    cond do
      length >= 300 -> 0.9
      length >= 150 -> 0.8
      length >= 60 -> 0.7
      true -> 0.6
    end
  end

  def score(_), do: 0.0
end

