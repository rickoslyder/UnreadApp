defmodule Unread.Digests.Tracking do
  @salt "digest-tracking"
  @max_age 60 * 60 * 24 * 30

  def sign_open_token(digest_id) do
    Phoenix.Token.sign(UnreadWeb.Endpoint, @salt, %{digest_id: digest_id})
  end

  def sign_click_token(digest_id, capture_id) do
    Phoenix.Token.sign(UnreadWeb.Endpoint, @salt, %{digest_id: digest_id, capture_id: capture_id})
  end

  def verify_open_token(token) do
    with {:ok, data} <- Phoenix.Token.verify(UnreadWeb.Endpoint, @salt, token, max_age: @max_age),
         {:ok, digest_id} <- fetch_value(data, :digest_id) do
      {:ok, digest_id}
    end
  end

  def verify_click_token(token) do
    with {:ok, data} <- Phoenix.Token.verify(UnreadWeb.Endpoint, @salt, token, max_age: @max_age),
         {:ok, digest_id} <- fetch_value(data, :digest_id),
         {:ok, capture_id} <- fetch_value(data, :capture_id) do
      {:ok, %{digest_id: digest_id, capture_id: capture_id}}
    end
  end

  defp fetch_value(map, key) when is_map(map) do
    cond do
      Map.has_key?(map, key) -> {:ok, Map.get(map, key)}
      Map.has_key?(map, Atom.to_string(key)) -> {:ok, Map.get(map, Atom.to_string(key))}
      true -> {:error, :missing}
    end
  end
end

