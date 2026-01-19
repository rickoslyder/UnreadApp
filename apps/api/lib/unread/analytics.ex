defmodule Unread.Analytics do
  import Ecto.Query

  alias Unread.Repo
  alias Unread.Analytics.Event

  def track(event_name, user_id, properties \\ %{}, opts \\ []) do
    %Event{}
    |> Event.changeset(%{
      event_name: event_name,
      user_id: user_id,
      properties: properties,
      session_id: Keyword.get(opts, :session_id),
      device_type: Keyword.get(opts, :device_type),
      source: Keyword.get(opts, :source)
    })
    |> Repo.insert()
  end

  def digest_open_rate(user_id, days \\ 30) do
    since = DateTime.add(DateTime.utc_now(), -days, :day)

    from(d in "digests",
      where: d.user_id == ^user_id and d.sent_at > ^since,
      select: %{total: count(d.id), opened: count(d.opened_at)}
    )
    |> Repo.one()
    |> case do
      %{total: 0} -> nil
      %{total: t, opened: o} -> Float.round(o / t * 100, 1)
      _ -> nil
    end
  end

  def unread_ratio(user_id, days \\ 30) do
    since = DateTime.add(DateTime.utc_now(), -days, :day)

    query = """
    SELECT
      COUNT(*) as total,
      COUNT(*) FILTER (WHERE NOT clicked) as unread
    FROM (
      SELECT c.id,
        EXISTS (
          SELECT 1 FROM digests d
          WHERE d.user_id = $1
            AND c.id = ANY(d.clicked_capture_ids)
        ) as clicked
      FROM captures c
      WHERE c.user_id = $1
        AND c.processed_at IS NOT NULL
        AND c.processed_at > $2
    ) sub
    """

    case Repo.query(query, [user_id, since]) do
      {:ok, %{rows: [[total, unread]]}} when total > 0 ->
        Float.round(unread / total * 100, 1)

      _ ->
        nil
    end
  end
end

