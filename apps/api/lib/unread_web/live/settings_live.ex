defmodule UnreadWeb.SettingsLive do
  use UnreadWeb, :live_view

  alias Unread.Accounts
  alias UnreadWeb.LiveHelpers

  @impl true
  def mount(_params, session, socket) do
    socket = LiveHelpers.assign_current_user(socket, session)
    user = socket.assigns.current_user

    {:ok,
     assign(socket,
       digest_time: user.digest_time || ~T[06:00:00],
       timezone: user.timezone || "UTC"
     )}
  end

  @impl true
  def handle_event("save", %{"digest_time" => digest_time, "timezone" => timezone}, socket) do
    user = socket.assigns.current_user

    {:ok, _} =
      Accounts.update_user(user, %{
        digest_time: parse_time(digest_time),
        timezone: timezone
      })

    {:noreply, assign(socket, digest_time: parse_time(digest_time), timezone: timezone)}
  end

  defp parse_time(time) when is_binary(time) do
    case Time.from_iso8601(time <> ":00") do
      {:ok, parsed} -> parsed
      _ -> ~T[06:00:00]
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="space-y-6">
      <h1 class="text-2xl font-semibold">Settings</h1>
      <form phx-submit="save" class="space-y-4">
        <div>
          <label class="text-sm text-zinc-400">Digest time</label>
          <input
            type="time"
            name="digest_time"
            value={Time.to_iso8601(@digest_time)}
            class="mt-1 block rounded-md border border-zinc-700 bg-zinc-900 px-3 py-2 text-sm"
          />
        </div>
        <div>
          <label class="text-sm text-zinc-400">Timezone</label>
          <input
            type="text"
            name="timezone"
            value={@timezone}
            class="mt-1 block w-full rounded-md border border-zinc-700 bg-zinc-900 px-3 py-2 text-sm"
          />
        </div>
        <button class="rounded-md bg-indigo-500 px-3 py-2 text-sm text-white">Save</button>
      </form>
      <form action="/app/billing/checkout" method="post" class="space-y-2">
        <input type="hidden" name="price" value="pro_monthly" />
        <button class="rounded-md border border-indigo-500 px-3 py-2 text-sm text-indigo-300">
          Upgrade to Pro
        </button>
      </form>
      <form action="/app/billing/portal" method="post" class="space-y-2">
        <button class="rounded-md border border-zinc-700 px-3 py-2 text-sm text-zinc-300">
          Manage billing
        </button>
      </form>
      <div class="rounded-lg border border-zinc-800 bg-zinc-900/60 p-4">
        <p class="text-sm text-zinc-300">Team</p>
        <p class="text-xs text-zinc-500">Invite teammates and share tags (coming soon).</p>
      </div>
    </div>
    """
  end
end

