defmodule Unread.Workers.GenerateDigestWorker do
  use Oban.Worker, queue: :digests, max_attempts: 2

  import Ecto.Query

  alias Unread.Repo
  alias Unread.Captures.Capture
  alias Unread.Digests
  alias Unread.Digests.Grouper

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"user_id" => user_id}}) do
    captures =
      Capture
      |> where([c], c.user_id == ^user_id and not is_nil(c.processed_at) and is_nil(c.digested_at))
      |> order_by([c], asc: c.processed_at)
      |> limit(20)
      |> Repo.all()

    if captures == [] do
      :ok
    else
      groups = Grouper.group_captures(captures)
      top_story = Grouper.top_story(captures)

      {:ok, digest} =
        Digests.create_digest(%{
          user_id: user_id,
          top_story_id: top_story && top_story.id,
          groups: groups,
          item_count: length(captures),
          scheduled_for: DateTime.utc_now()
        })

      Repo.update_all(from(c in Capture, where: c.id in ^Enum.map(captures, & &1.id)), set: [digested_at: DateTime.utc_now()])

      %{digest_id: digest.id}
      |> Unread.Workers.SendDigestWorker.new()
      |> Oban.insert()

      :ok
    end
  end
end

