defmodule UnreadWeb.Live.Components.StatsCard do
  use Phoenix.Component

  attr :label, :string, required: true
  attr :value, :string, required: true

  def stats_card(assigns) do
    ~H"""
    <div class="rounded-lg border border-zinc-800 bg-zinc-900/60 p-4">
      <p class="text-xs text-zinc-400"><%= @label %></p>
      <p class="text-xl font-semibold text-white"><%= @value %></p>
    </div>
    """
  end
end

