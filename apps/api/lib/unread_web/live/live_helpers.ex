defmodule UnreadWeb.LiveHelpers do
  import Phoenix.Component

  alias Unread.Accounts.Auth

  def assign_current_user(socket, session) do
    case session["user_token"] do
      nil ->
        assign(socket, :current_user, nil)

      token ->
        case Auth.validate_token(token, "session") do
          {:ok, user} -> assign(socket, :current_user, user)
          {:error, _} -> assign(socket, :current_user, nil)
        end
    end
  end
end

