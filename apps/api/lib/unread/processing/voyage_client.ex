defmodule Unread.Processing.VoyageClient do
  @endpoint "https://api.voyageai.com/v1/embeddings"

  def embed(text, model \\ "voyage-3.5") do
    api_key = api_key()

    body =
      %{
        model: model,
        input: [text],
        truncation: true
      }
      |> Jason.encode!()

    headers = [
      {"content-type", "application/json"},
      {"authorization", "Bearer #{api_key}"}
    ]

    request = Finch.build(:post, @endpoint, headers, body)

    case Finch.request(request, Unread.Finch) do
      {:ok, %{status: 200, body: response_body}} ->
        decode_response(response_body)

      {:ok, %{status: status, body: response_body}} ->
        {:error, {:voyage_error, status, response_body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp decode_response(body) do
    with {:ok, decoded} <- Jason.decode(body),
         [%{"embedding" => embedding} | _] <- decoded["data"] do
      {:ok, embedding}
    else
      _ -> {:error, :invalid_response}
    end
  end

  defp api_key do
    Application.fetch_env!(:unread, __MODULE__)[:api_key] ||
      raise "VOYAGE_API_KEY is required"
  end
end

