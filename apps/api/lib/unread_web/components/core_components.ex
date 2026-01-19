defmodule UnreadWeb.CoreComponents do
  use Phoenix.Component

  attr :class, :string, default: nil
  slot :inner_block, required: true

  def card(assigns) do
    ~H"""
    <div class={["rounded-lg border border-zinc-800 bg-zinc-900/60 p-4", @class]}>
      <%= render_slot(@inner_block) %>
    </div>
    """
  end

  attr :label, :string, required: true
  attr :class, :string, default: nil

  def badge(assigns) do
    ~H"""
    <span class={["inline-flex items-center rounded-full bg-zinc-800 px-2 py-1 text-xs text-zinc-300", @class]}>
      <%= @label %>
    </span>
    """
  end

  attr :label, :string, required: true
  attr :variant, :string, default: "primary"
  attr :type, :string, default: "button"
  attr :class, :string, default: nil
  slot :inner_block

  def button(assigns) do
    class =
      case assigns.variant do
        "ghost" -> "bg-transparent text-zinc-200 hover:text-white"
        "secondary" -> "bg-zinc-800 text-white hover:bg-zinc-700"
        _ -> "bg-indigo-500 text-white hover:bg-indigo-400"
      end

    assigns = assign(assigns, :button_class, class)

    ~H"""
    <button type={@type} class={["rounded-md px-3 py-2 text-sm font-medium", @button_class, @class]}>
      <%= render_slot(@inner_block) || @label %>
    </button>
    """
  end
end

