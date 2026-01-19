defmodule UnreadWeb.Plugs.PlanGatePlug do
  import Plug.Conn
  import Phoenix.Controller

  alias Unread.Billing

  def init(opts), do: opts

  def call(conn, required_feature: feature) do
    user = conn.assigns.current_user

    if Billing.feature_allowed?(user, feature) do
      conn
    else
      conn
      |> put_status(:forbidden)
      |> json(%{
        error: "upgrade_required",
        message: upgrade_message(user),
        plan_required: required_plan(feature)
      })
      |> halt()
    end
  end

  defp required_plan(feature) when feature in [:shared_tags, :team_digest, :admin_dashboard], do: "team"
  defp required_plan(_), do: "pro"

  defp upgrade_message(user) do
    if user.plan == "trial" and Billing.trial_expired?(user) do
      "Your trial has ended. Upgrade to continue reading for you."
    else
      "This feature requires a Pro subscription."
    end
  end
end

