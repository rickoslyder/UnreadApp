defmodule Unread.Workers.SendDigestWorker do
  use Oban.Worker, queue: :emails, max_attempts: 3

  alias Unread.Digests
  alias Unread.Analytics
  alias Unread.Mailer.DigestEmail
  alias Unread.Repo

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"digest_id" => digest_id}}) do
    digest = Digests.get_digest!(digest_id)

    case DigestEmail.deliver(digest) do
      {:ok, _} ->
        digest
        |> Ecto.Changeset.change(%{sent_at: DateTime.utc_now()})
        |> Repo.update()

        Analytics.track("digest_sent", digest.user_id, %{
          item_count: digest.item_count,
          time_saved_minutes: digest.time_saved_minutes
        })

        :ok

      {:error, reason} ->
        {:error, reason}
    end
  end
end

