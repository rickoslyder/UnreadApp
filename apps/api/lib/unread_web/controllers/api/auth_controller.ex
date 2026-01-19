defmodule UnreadWeb.API.AuthController do
  use UnreadWeb, :controller

  alias Unread.Accounts.Auth
  alias Unread.Guardian

  def login(conn, %{"email" => email, "password" => password}) do
    case Auth.authenticate_by_password(email, password) do
      {:ok, user} ->
        {:ok, token, _claims} = Guardian.encode_and_sign(user)

        json(conn, %{token: token})

      {:error, _} ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "invalid_credentials"})
    end
  end

  def login(conn, _params) do
    conn
    |> put_status(:bad_request)
    |> json(%{error: "email_and_password_required"})
  end
end

