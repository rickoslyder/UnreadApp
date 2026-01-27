defmodule Unread.Captures do
  import Ecto.Query

  alias Unread.Repo
  alias Unread.Billing
  alias Unread.Captures.{Capture, Tag, UrlCanonicalizer, DuplicateDetector}

  def get_capture!(id), do: Repo.get!(Capture, id) |> Repo.preload(:tags)

  def get_capture_for_user!(user_id, id) do
    Capture
    |> where([c], c.user_id == ^user_id and c.id == ^id)
    |> Repo.one!()
    |> Repo.preload(:tags)
  end

  def list_captures(user_id, opts \\ []) do
    page = Keyword.get(opts, :page, 1)
    per_page = Keyword.get(opts, :per_page, 20)

    Capture
    |> where([c], c.user_id == ^user_id)
    |> order_by([c], desc: c.inserted_at)
    |> limit(^per_page)
    |> offset(^(per_page * (page - 1)))
    |> Repo.all()
    |> Repo.preload(:tags)
  end

  def stats(user_id) do
    total =
      Capture
      |> where([c], c.user_id == ^user_id)
      |> select([c], count(c.id))
      |> Repo.one()

    pending =
      Capture
      |> where([c], c.user_id == ^user_id and is_nil(c.processed_at))
      |> select([c], count(c.id))
      |> Repo.one()

    digests =
      from(d in "digests", where: d.user_id == ^user_id, select: count(d.id))
      |> Repo.one()

    %{total: total || 0, pending: pending || 0, digests: digests || 0}
  end

  def create_capture(user, attrs) do
    attrs =
      attrs
      |> Map.put(:user_id, user.id)
      |> Map.put(:canonical_url, UrlCanonicalizer.canonicalize(attrs[:url] || attrs["url"]))
      |> Map.put(:content_hash, compute_content_hash(attrs[:content] || attrs["content"]))
      |> Map.put(:word_count, count_words(attrs[:content] || attrs["content"]))
      |> Map.put(:estimated_read_time, estimate_read_time(attrs[:content] || attrs["content"]))

    tags = Map.get(attrs, :tags) || Map.get(attrs, "tags") || []

    %Capture{}
    |> Capture.changeset(Map.drop(attrs, [:tags, "tags"]))
    |> Repo.insert()
    |> case do
      {:ok, capture} ->
        maybe_attach_tags(capture, user, tags)

        # Reverse-trial economics: after trial expires (or free plan), captures are allowed
        # but AI processing + digest generation must stop.
        if Billing.feature_allowed?(user, :digest_access) do
          %{capture_id: capture.id}
          |> Unread.Workers.ProcessCaptureWorker.new(priority: if(capture.urgent, do: 0, else: 2))
          |> Oban.insert()
        end

        {:ok, capture}

      error ->
        error
    end
  end

  def update_capture(%Capture{} = capture, attrs) do
    capture
    |> Capture.changeset(attrs)
    |> Repo.update()
  end

  def archive_capture(%Capture{} = capture) do
    update_capture(capture, %{archived_at: DateTime.utc_now()})
  end

  def resurface_capture(%Capture{} = capture) do
    update_capture(capture, %{resurfaced_at: DateTime.utc_now(), digested_at: nil})
  end

  def create_tag(attrs) do
    %Tag{}
    |> Tag.changeset(attrs)
    |> Repo.insert()
  end

  def delete_capture(%Capture{} = capture), do: Repo.delete(capture)

  def check_duplicate(user_id, url, content) do
    canonical = UrlCanonicalizer.canonicalize(url)
    DuplicateDetector.check(user_id, canonical, content)
  end

  defp maybe_attach_tags(_capture, _user, []), do: :ok

  defp maybe_attach_tags(capture, user, tags) do
    tag_records =
      tags
      |> Enum.map(&String.trim/1)
      |> Enum.reject(&(&1 == ""))
      |> Enum.uniq()
      |> Enum.map(fn tag_name ->
        Repo.get_by(Tag, user_id: user.id, name: tag_name) ||
          Repo.insert!(Tag.changeset(%Tag{}, %{user_id: user.id, name: tag_name}))
      end)

    capture
    |> Repo.preload(:tags)
    |> Ecto.Changeset.change()
    |> Ecto.Changeset.put_assoc(:tags, tag_records)
    |> Repo.update()

    :ok
  end

  defp compute_content_hash(nil), do: nil
  defp compute_content_hash(""), do: nil
  defp compute_content_hash(content), do: DuplicateDetector.compute_simhash(content) |> Integer.to_string()

  defp count_words(nil), do: nil
  defp count_words(""), do: nil
  defp count_words(content), do: String.split(content) |> length()

  defp estimate_read_time(nil), do: nil
  defp estimate_read_time(""), do: nil

  defp estimate_read_time(content) do
    words = count_words(content)
    max(1, Float.ceil(words / 200) |> trunc())
  end
end

