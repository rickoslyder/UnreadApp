defmodule Unread.Processing.QuoteExtractor do
  @max_quotes 5

  def extract_quotes(nil), do: []
  def extract_quotes(""), do: []

  def extract_quotes(content) do
    content
    |> String.split(~r/[.!?]\s+/)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.take(@max_quotes)
  end
end

