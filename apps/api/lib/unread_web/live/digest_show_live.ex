defmodule UnreadWeb.DigestShowLive do
  use UnreadWeb, :live_view

  alias Unread.Digests
  alias UnreadWeb.LiveHelpers

  @impl true
  def mount(%{"id" => id}, session, socket) do
    socket = LiveHelpers.assign_current_user(socket, session)
    digest = Digests.get_digest!(id)
    {:ok, assign(socket, digest: digest)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="space-y-4">
      <h1 class="text-2xl font-semibold">Digest</h1>
      <p class="text-sm text-zinc-400"><%= @digest.item_count %> items</p>
      <div class="space-y-4">
        <%= for group <- @digest.groups || [] do %>
          <div class="rounded-lg border border-zinc-800 bg-zinc-900/60 p-4">
            <p class="text-sm font-semibold text-white"><%= group["name"] %></p>
            <%= for item <- group["items"] do %>
              <p class="text-xs text-zinc-300"><strong><%= item["title"] %></strong> — <%= item["summary"] %></p>
            <% end %>
          </div>
        <% end %>
      </div>
    </div>
    """
  end
end

