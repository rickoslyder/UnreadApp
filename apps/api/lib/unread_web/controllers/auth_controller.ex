defmodule UnreadWeb.AuthController do
  use UnreadWeb, :controller

  alias Unread.Accounts.Auth

  def login(conn, _params) do
    html(conn, """
    <html>
      <body style="background:#0b0b0b;color:#fff;font-family:system-ui;padding:40px;">
        <h1>Login</h1>
        <form method="post" action="/session">
          <input type="email" name="email" placeholder="Email" />
          <input type="password" name="password" placeholder="Password" />
          <button type="submit">Sign in</button>
        </form>
      </body>
    </html>
    """)
  end

  def signup(conn, _params) do
    html(conn, """
    <html>
      <body style="background:#0b0b0b;color:#fff;font-family:system-ui;padding:40px;">
        <h1>Sign up</h1>
        <form method="post" action="/session">
          <input type="email" name="email" placeholder="Email" />
          <input type="password" name="password" placeholder="Password" />
          <button type="submit">Start trial</button>
        </form>
      </body>
    </html>
    """)
  end

  def create_session(conn, %{"email" => email, "password" => password}) do
    case Auth.authenticate_by_password(email, password) do
      {:ok, user} ->
        {:ok, token} = Auth.create_session(user)

        conn
        |> put_session(:user_token, token)
        |> redirect(to: "/app")

      {:error, _} ->
        conn
        |> put_status(:unauthorized)
        |> text("Invalid credentials")
    end
  end

  def delete_session(conn, _params) do
    conn
    |> configure_session(drop: true)
    |> redirect(to: "/")
  end

  def google_request(conn, _params) do
    text(conn, "Google OAuth coming soon.")
  end

  def google_callback(conn, _params) do
    text(conn, "Google OAuth callback coming soon.")
  end
end

