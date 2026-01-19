defmodule Unread.Processing.Embedder do
  alias Unread.Processing.VoyageClient

  def generate_embedding(text) when is_binary(text) and byte_size(text) > 0 do
    with {:ok, embedding} <- VoyageClient.embed(text) do
      {:ok, Pgvector.new(embedding)}
    end
  end

  def generate_embedding(_), do: {:ok, nil}
end

