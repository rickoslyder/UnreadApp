defmodule UnreadWeb.Live.Components.CaptureCard do
  use Phoenix.Component

  attr :capture, :map, required: true
  attr :on_archive, :string, required: true

  def capture_card(assigns) do
    ~H"""
    <div class="rounded-lg border border-zinc-800 bg-zinc-900/60 p-4">
      <p class="text-sm font-semibold text-white"><%= @capture.title || @capture.url %></p>
      <p class="text-xs text-zinc-400 mt-1"><%= @capture.summary || "Processing..." %></p>
      <div class="mt-3 flex gap-2">
        <button
          phx-click={@on_archive}
          phx-value-id={@capture.id}
          class="rounded-md border border-zinc-700 px-2 py-1 text-xs text-zinc-200"
        >
          Archive
        </button>
        <a href={@capture.url} class="text-xs text-indigo-400">
          View original →
        </a>
      </div>
    </div>
    """
  end
end

