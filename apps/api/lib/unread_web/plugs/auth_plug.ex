defmodule UnreadWeb.Plugs.AuthPlug do
  import Plug.Conn

  alias Unread.Accounts.Auth

  def init(opts), do: opts

  def call(conn, _opts) do
    case get_session(conn, :user_token) do
      nil ->
        conn

      token ->
        case Auth.validate_token(token, "session") do
          {:ok, user} -> assign(conn, :current_user, user)
          {:error, _} -> conn
        end
    end
  end
end

