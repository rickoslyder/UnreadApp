defmodule Unread.Workers.ProcessCaptureWorker do
  use Oban.Worker, queue: :processing, max_attempts: 3, priority: 2

  alias Unread.Captures
  alias Unread.Processing
  alias Unread.Processing.ModelRouter

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"capture_id" => capture_id}}) do
    capture = Captures.get_capture!(capture_id)

    # Safety check: if the user is no longer entitled to AI processing (trial expired/free),
    # do nothing and avoid burning tokens.
    user = Unread.Accounts.get_user!(capture.user_id)

    if capture.processed_at do
      :ok
    else
      if Unread.Billing.feature_allowed?(user, :digest_access) do
        process_capture(capture)
      else
        :ok
      end
    end
  end

  defp process_capture(capture) do
    with {:ok, model} <- ModelRouter.select_model(capture),
         {:ok, summary_result} <- Processing.summarize(capture, model),
         {:ok, embedding} <- Processing.generate_embedding(capture) do
      Captures.update_capture(capture, %{
        summary: summary_result.summary,
        summary_model: model,
        summary_confidence: summary_result.confidence,
        embedding: embedding,
        processed_at: DateTime.utc_now()
      })

      :ok
    else
      {:error, :low_confidence, quotes} ->
        Captures.update_capture(capture, %{
          summary: nil,
          key_quotes: quotes,
          summary_confidence: 0.0,
          processed_at: DateTime.utc_now()
        })

        :ok

      {:error, reason} ->
        {:error, reason}
    end
  end
end

