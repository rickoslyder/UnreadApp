defmodule Unread.Processing.AnthropicClient do
  @endpoint "https://api.anthropic.com/v1/messages"
  @anthropic_version "2023-06-01"

  def summarize(content, model) do
    api_key = api_key()

    prompt = """
    Summarize the following content in Smart Brevity style.
    Use 2-4 bullet sentences of 8-14 words each.
    Include a short \"Why it matters\" line if important.

    Content:
    #{content}
    """

    body =
      %{
        model: model,
        max_tokens: 600,
        temperature: 0.3,
        messages: [
          %{role: "user", content: prompt}
        ]
      }
      |> Jason.encode!()

    headers = [
      {"content-type", "application/json"},
      {"x-api-key", api_key},
      {"anthropic-version", @anthropic_version}
    ]

    request = Finch.build(:post, @endpoint, headers, body)

    case Finch.request(request, Unread.Finch) do
      {:ok, %{status: 200, body: response_body}} ->
        decode_response(response_body)

      {:ok, %{status: status, body: response_body}} ->
        {:error, {:anthropic_error, status, response_body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp decode_response(body) do
    with {:ok, decoded} <- Jason.decode(body),
         [%{"text" => text} | _] <- decoded["content"] do
      {:ok, text}
    else
      _ -> {:error, :invalid_response}
    end
  end

  defp api_key do
    Application.fetch_env!(:unread, __MODULE__)[:api_key] ||
      raise "ANTHROPIC_API_KEY is required"
  end
end

