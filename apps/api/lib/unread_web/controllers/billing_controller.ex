defmodule UnreadWeb.BillingController do
  use UnreadWeb, :controller

  alias Unread.Billing

  def checkout(conn, %{"price" => price_key}) do
    user = conn.assigns.current_user

    with {:ok, session} <- Billing.create_checkout_session(user, to_price_key(price_key)) do
      redirect(conn, external: session.url)
    else
      _ ->
        conn
        |> put_status(:bad_request)
        |> text("Unable to start checkout")
    end
  end

  def portal(conn, _params) do
    user = conn.assigns.current_user

    with {:ok, session} <- Billing.create_portal_session(user) do
      redirect(conn, external: session.url)
    else
      _ ->
        conn
        |> put_status(:bad_request)
        |> text("Unable to open billing portal")
    end
  end

  defp to_price_key("pro_monthly"), do: :pro_monthly
  defp to_price_key("pro_annual"), do: :pro_annual
  defp to_price_key("team_monthly"), do: :team_monthly
  defp to_price_key("team_annual"), do: :team_annual
  defp to_price_key(_), do: :pro_monthly
end

