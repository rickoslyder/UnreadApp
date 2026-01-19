defmodule Unread.Workers.DigestSchedulerWorker do
  use Oban.Worker, queue: :digests, max_attempts: 1

  alias Unread.Accounts
  alias Unread.Digests

  @impl Oban.Worker
  def perform(_job) do
    now = DateTime.utc_now()

    Accounts.list_digest_users()
    |> Enum.each(fn user ->
      with {:ok, local_now} <- DateTime.shift_zone(now, user.timezone || "UTC"),
           true <- due_for_digest?(local_now, user.digest_time || ~T[06:00:00]),
           false <- Digests.has_digest_for_date?(user.id, DateTime.to_date(local_now), user.timezone || "UTC") do
        %{user_id: user.id}
        |> Unread.Workers.GenerateDigestWorker.new()
        |> Oban.insert()
      else
        _ -> :ok
      end
    end)

    :ok
  end

  defp due_for_digest?(local_now, digest_time) do
    %{hour: hour, minute: minute} = local_now
    %{hour: digest_hour, minute: digest_minute} = digest_time

    hour == digest_hour and minute >= digest_minute and minute < digest_minute + 15
  end
end

