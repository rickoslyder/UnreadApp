defmodule UnreadWeb.DashboardLive do
  use UnreadWeb, :live_view

  alias Unread.Captures
  alias Unread.Digests
  alias UnreadWeb.Live.Components.StatsCard
  alias UnreadWeb.LiveHelpers

  @impl true
  def mount(_params, session, socket) do
    socket = LiveHelpers.assign_current_user(socket, session)

    if connected?(socket) do
      {:ok, assign_dashboard(socket)}
    else
      {:ok, assign_dashboard(socket)}
    end
  end

  defp assign_dashboard(socket) do
    user = socket.assigns.current_user

    stats = Captures.stats(user.id)
    latest_digest = Digests.list_digests(user.id) |> List.first()

    socket
    |> assign(:stats, stats)
    |> assign(:latest_digest, latest_digest)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="space-y-6">
      <h1 class="text-2xl font-semibold">Good morning</h1>
      <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
        <StatsCard.stats_card label="Total captures" value={to_string(@stats.total)} />
        <StatsCard.stats_card label="Pending processing" value={to_string(@stats.pending)} />
        <StatsCard.stats_card label="Digests sent" value={to_string(@stats.digests)} />
      </div>
      <div class="rounded-lg border border-zinc-800 bg-zinc-900/60 p-4">
        <p class="text-sm text-zinc-400">Latest digest</p>
        <%= if @latest_digest do %>
          <p class="text-white"><%= @latest_digest.item_count %> items</p>
        <% else %>
          <p class="text-zinc-400">No digests yet.</p>
        <% end %>
      </div>
    </div>
    """
  end
end

