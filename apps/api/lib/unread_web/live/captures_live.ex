defmodule UnreadWeb.CapturesLive do
  use UnreadWeb, :live_view

  alias Unread.Analytics
  alias Unread.Captures
  alias UnreadWeb.Live.Components.CaptureCard
  alias UnreadWeb.LiveHelpers

  @impl true
  def mount(_params, session, socket) do
    socket = LiveHelpers.assign_current_user(socket, session)
    {:ok, load_captures(socket, 1)}
  end

  @impl true
  def handle_event("archive", %{"id" => id}, socket) do
    user = socket.assigns.current_user
    capture = Captures.get_capture_for_user!(user.id, id)
    {:ok, _} = Captures.archive_capture(capture)
    Analytics.track("capture_archived", user.id, %{capture_id: capture.id})
    {:noreply, load_captures(socket, socket.assigns.page)}
  end

  @impl true
  def handle_params(params, _url, socket) do
    page = (params["page"] || "1") |> String.to_integer()
    {:noreply, load_captures(socket, page)}
  end

  defp load_captures(socket, page) do
    user = socket.assigns.current_user
    captures = Captures.list_captures(user.id, page: page, per_page: 20)

    socket
    |> assign(:captures, captures)
    |> assign(:page, page)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="space-y-4">
      <h1 class="text-2xl font-semibold">Captures</h1>
      <div class="grid gap-4">
        <%= for capture <- @captures do %>
          <CaptureCard.capture_card capture={capture} on_archive="archive" />
        <% end %>
      </div>
    </div>
    """
  end
end

