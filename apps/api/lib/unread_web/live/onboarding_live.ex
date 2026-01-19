defmodule UnreadWeb.OnboardingLive do
  use UnreadWeb, :live_view

  alias Unread.Accounts
  alias Unread.Analytics
  alias UnreadWeb.LiveHelpers

  @impl true
  def mount(_params, session, socket) do
    socket = LiveHelpers.assign_current_user(socket, session)
    {:ok, assign(socket, step: 1, topics: [])}
  end

  @impl true
  def handle_event("next", params, socket) do
    topics = Map.get(params, "topics", []) |> List.wrap()
    {:noreply, assign(socket, step: socket.assigns.step + 1, topics: topics)}
  end

  @impl true
  def handle_event("complete", _params, socket) do
    user = socket.assigns.current_user
    {:ok, _} = Accounts.update_user(user, %{onboarding_completed_at: DateTime.utc_now()})
    Analytics.track("onboarding_completed", user.id, %{
      topics_selected: socket.assigns.topics
    })

    {:noreply, push_navigate(socket, to: "/app")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="space-y-6">
      <h1 class="text-2xl font-semibold">Welcome to Unread</h1>

      <%= if @step == 1 do %>
        <form phx-submit="next" class="space-y-4">
          <p class="text-sm text-zinc-400">What do you pretend to read?</p>
          <div class="grid grid-cols-2 gap-2 text-sm">
            <label><input type="checkbox" name="topics[]" value="AI/ML" /> AI/ML</label>
            <label><input type="checkbox" name="topics[]" value="Frontend" /> Frontend</label>
            <label><input type="checkbox" name="topics[]" value="Backend" /> Backend</label>
            <label><input type="checkbox" name="topics[]" value="Security" /> Security</label>
            <label><input type="checkbox" name="topics[]" value="Product" /> Product</label>
            <label><input type="checkbox" name="topics[]" value="Business" /> Business</label>
          </div>
          <button class="rounded-md bg-indigo-500 px-3 py-2 text-sm text-white">Next</button>
        </form>
      <% end %>

      <%= if @step == 2 do %>
        <div class="space-y-4">
          <p class="text-sm text-zinc-400">Here is a sample digest preview.</p>
          <div class="rounded-lg border border-zinc-800 bg-zinc-900/60 p-4">
            <p class="text-white">Top story</p>
            <p class="text-xs text-zinc-400">AI summaries arrive at 6 AM.</p>
          </div>
          <button phx-click="next" class="rounded-md bg-indigo-500 px-3 py-2 text-sm text-white">
            Install extension
          </button>
        </div>
      <% end %>

      <%= if @step >= 3 do %>
        <div class="space-y-4">
          <p class="text-sm text-zinc-400">Install the extension to capture your first article.</p>
          <a class="text-indigo-400 text-sm" href="https://chrome.google.com/webstore">
            Add to Chrome →
          </a>
          <button phx-click="complete" class="rounded-md bg-indigo-500 px-3 py-2 text-sm text-white">
            Finish
          </button>
        </div>
      <% end %>
    </div>
    """
  end
end

