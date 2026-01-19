defmodule Unread.Captures.DuplicateDetector do
  import Ecto.Query
  import Bitwise

  alias Unread.Repo
  alias Unread.Captures.Capture

  @simhash_bits 64
  @similarity_threshold 0.95
  @recent_limit 200

  def check(user_id, canonical_url, content) do
    case Repo.get_by(Capture, user_id: user_id, canonical_url: canonical_url) do
      %Capture{} = existing ->
        {:ok, %{type: :url_match, original: existing}}

      nil ->
        check_content_similarity(user_id, content)
    end
  end

  def compute_simhash(content) when is_binary(content) do
    tokens = tokenize(content)
    weights = Enum.reduce(tokens, List.duplicate(0, @simhash_bits), &add_token/2)

    weights
    |> Enum.with_index()
    |> Enum.reduce(0, fn {weight, index}, acc ->
      if weight >= 0, do: bor(acc, 1 <<< index), else: acc
    end)
  end

  defp check_content_similarity(_user_id, nil), do: {:ok, %{type: :new}}
  defp check_content_similarity(_user_id, ""), do: {:ok, %{type: :new}}

  defp check_content_similarity(user_id, content) do
    simhash = compute_simhash(content)

    candidates =
      Capture
      |> where([c], c.user_id == ^user_id and not is_nil(c.content_hash))
      |> order_by([c], desc: c.inserted_at)
      |> limit(@recent_limit)
      |> Repo.all()

    case Enum.find(candidates, &similar?(&1, simhash)) do
      nil -> {:ok, %{type: :new}}
      capture -> {:ok, %{type: :content_match, original: capture}}
    end
  end

  defp similar?(%Capture{content_hash: nil}, _simhash), do: false

  defp similar?(%Capture{content_hash: content_hash}, simhash) do
    case Integer.parse(content_hash) do
      {stored, _} ->
        similarity = 1.0 - hamming_distance(stored, simhash) / @simhash_bits
        similarity >= @similarity_threshold

      :error ->
        false
    end
  end

  defp hamming_distance(a, b) do
    a
    |> bxor(b)
    |> popcount()
  end

  defp popcount(0), do: 0
  defp popcount(n), do: (n &&& 1) + popcount(n >>> 1)

  defp tokenize(content) do
    content
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9\s]/u, " ")
    |> String.split(~r/\s+/, trim: true)
  end

  defp add_token(token, weights) do
    hash =
      :crypto.hash(:sha256, token)
      |> binary_part(0, 8)
      |> :binary.decode_unsigned()

    Enum.with_index(weights)
    |> Enum.map(fn {weight, index} ->
      bit = (hash >>> index) &&& 1
      if bit == 1, do: weight + 1, else: weight - 1
    end)
  end
end

