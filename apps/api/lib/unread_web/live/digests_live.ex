defmodule UnreadWeb.DigestsLive do
  use UnreadWeb, :live_view

  alias Unread.Billing
  alias Unread.Digests
  alias UnreadWeb.LiveHelpers

  @impl true
  def mount(_params, session, socket) do
    socket = LiveHelpers.assign_current_user(socket, session)
    user = socket.assigns.current_user

    if Billing.feature_allowed?(user, :digest_access) do
      digests = Digests.list_digests(user.id)
      {:ok, assign(socket, digests: digests)}
    else
      {:ok,
       socket
       |> put_flash(:error, "Upgrade to access digests.")
       |> push_navigate(to: "/app/settings")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="space-y-4">
      <h1 class="text-2xl font-semibold">Digests</h1>
      <div class="space-y-3">
        <%= for digest <- @digests do %>
          <div class="rounded-lg border border-zinc-800 bg-zinc-900/60 p-4">
            <p class="text-sm text-zinc-300"><%= digest.item_count %> items</p>
            <a class="text-indigo-400 text-xs" href={"/app/digests/#{digest.id}"}>View →</a>
          </div>
        <% end %>
      </div>
    </div>
    """
  end
end

