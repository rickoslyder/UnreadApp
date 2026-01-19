defmodule Unread.Digests do
  import Ecto.Query

  alias Unread.Repo
  alias Unread.Digests.Digest

  def create_digest(attrs) do
    %Digest{}
    |> Digest.changeset(attrs)
    |> Repo.insert()
  end

  def list_digests(user_id) do
    Digest
    |> where([d], d.user_id == ^user_id)
    |> order_by([d], desc: d.sent_at)
    |> Repo.all()
  end

  def has_digest_for_date?(user_id, date, timezone) do
    {:ok, start_local} = DateTime.new(date, ~T[00:00:00], timezone)
    {:ok, end_local} = DateTime.new(date, ~T[23:59:59], timezone)
    {:ok, start_utc} = DateTime.shift_zone(start_local, "Etc/UTC")
    {:ok, end_utc} = DateTime.shift_zone(end_local, "Etc/UTC")

    Digest
    |> where([d], d.user_id == ^user_id)
    |> where([d], d.scheduled_for >= ^start_utc and d.scheduled_for <= ^end_utc)
    |> select([d], count(d.id))
    |> Repo.one()
    |> Kernel.>(0)
  rescue
    _ -> false
  end

  def get_digest!(id), do: Repo.get!(Digest, id)

  def mark_opened(%Digest{} = digest) do
    digest
    |> Digest.changeset(%{opened_at: DateTime.utc_now()})
    |> Repo.update()
  end

  def record_click(%Digest{} = digest, capture_id) do
    updated =
      (digest.clicked_capture_ids || [])
      |> Enum.uniq()
      |> Kernel.++([capture_id])
      |> Enum.uniq()

    digest
    |> Digest.changeset(%{clicked_capture_ids: updated})
    |> Repo.update()
  end
end

