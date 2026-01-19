defmodule Unread.Mailer.ResendClient do
  @endpoint "https://api.resend.com/emails"

  def send_email(%{from: from, to: to, subject: subject, html: html}) do
    api_key = api_key()

    body =
      %{
        from: from,
        to: List.wrap(to),
        subject: subject,
        html: html
      }
      |> Jason.encode!()

    headers = [
      {"content-type", "application/json"},
      {"authorization", "Bearer #{api_key}"}
    ]

    request = Finch.build(:post, @endpoint, headers, body)

    case Finch.request(request, Unread.Finch) do
      {:ok, %{status: status, body: response}} when status in [200, 201] ->
        {:ok, response}

      {:ok, %{status: status, body: response}} ->
        {:error, {:resend_error, status, response}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp api_key do
    Application.fetch_env!(:unread, Unread.Mailer)[:api_key] ||
      raise "RESEND_API_KEY is required"
  end
end

