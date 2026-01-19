defmodule Unread.ConnCase do
  use ExUnit.CaseTemplate

  using do
    quote do
      use Phoenix.ConnTest
      alias UnreadWeb.Router.Helpers, as: Routes

      @endpoint UnreadWeb.Endpoint
    end
  end

  setup tags do
    Unread.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end

