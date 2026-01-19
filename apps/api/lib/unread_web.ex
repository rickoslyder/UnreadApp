defmodule UnreadWeb do
  def controller do
    quote do
      use Phoenix.Controller,
        namespace: UnreadWeb,
        formats: [:html, :json],
        layouts: [html: UnreadWeb.Layouts]

      import Plug.Conn
      use Gettext, backend: UnreadWeb.Gettext
      alias UnreadWeb.Router.Helpers, as: Routes
    end
  end

  def view do
    quote do
      use Phoenix.View,
        root: "lib/unread_web/templates",
        namespace: UnreadWeb

      import Phoenix.Controller,
        only: [get_flash: 1, view_module: 1, view_template: 1]

      import UnreadWeb.ErrorHelpers
      use Gettext, backend: UnreadWeb.Gettext
      alias UnreadWeb.Router.Helpers, as: Routes
    end
  end

  def live_view do
    quote do
      use Phoenix.LiveView,
        layout: {UnreadWeb.Layouts, :app}

      unquote(html_helpers())
    end
  end

  def live_component do
    quote do
      use Phoenix.LiveComponent
      unquote(html_helpers())
    end
  end

  def component do
    quote do
      use Phoenix.Component
      unquote(html_helpers())
    end
  end

  def router do
    quote do
      use Phoenix.Router
      import Plug.Conn
      import Phoenix.Controller
      import Phoenix.LiveView.Router
    end
  end

  defp html_helpers do
    quote do
      use Phoenix.HTML
      import Phoenix.LiveView.Helpers
      import Phoenix.Component
      import UnreadWeb.CoreComponents
      use Gettext, backend: UnreadWeb.Gettext
      alias UnreadWeb.Router.Helpers, as: Routes
    end
  end

  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end

