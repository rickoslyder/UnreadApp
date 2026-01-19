defmodule Unread.Workers.ForgottenGemsWorker do
  use Oban.Worker, queue: :digests, max_attempts: 1

  import Ecto.Query

  alias Unread.Repo
  alias Unread.Accounts
  alias Unread.Captures.Capture
  alias Unread.Digests
  alias Unread.Workers.SendDigestWorker
  alias Unread.Digests.Grouper

  @impl Oban.Worker
  def perform(_job) do
    cutoff = DateTime.add(DateTime.utc_now(), -90, :day)

    Accounts.list_digest_users()
    |> Enum.each(fn user ->
      stale =
        Capture
        |> where([c], c.user_id == ^user.id and c.inserted_at < ^cutoff and is_nil(c.archived_at))
        |> limit(5)
        |> Repo.all()

      if stale != [] do
        groups = Grouper.group_captures(stale)
        top_story = Grouper.top_story(stale)

        {:ok, digest} =
          Digests.create_digest(%{
          user_id: user.id,
          top_story_id: top_story && top_story.id,
          groups: groups,
          item_count: length(stale),
          scheduled_for: DateTime.utc_now()
          })

        %{digest_id: digest.id}
        |> SendDigestWorker.new()
        |> Oban.insert()
      end
    end)

    :ok
  end
end

