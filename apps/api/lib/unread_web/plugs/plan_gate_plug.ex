defmodule UnreadWeb.Plugs.PlanGatePlug do
  import Plug.Conn
  import Phoenix.Controller

  @free_features [:capture_create, :capture_list]
  @pro_features [:digest_access, :search, :archive, :tags]
  @team_features [:shared_tags, :team_digest, :admin_dashboard]

  def init(opts), do: opts

  def call(conn, required_feature: feature) do
    user = conn.assigns.current_user

    if feature_allowed?(user, feature) do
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

  defp feature_allowed?(user, feature) do
    cond do
      feature in @free_features -> true
      user.plan == "trial" and not trial_expired?(user) -> true
      user.plan in ["pro", "team"] and feature in @pro_features -> true
      user.plan == "team" and feature in @team_features -> true
      true -> false
    end
  end

  defp trial_expired?(user) do
    case user.trial_ends_at do
      nil -> true
      ends_at -> DateTime.compare(ends_at, DateTime.utc_now()) == :lt
    end
  end

  defp required_plan(feature) when feature in @team_features, do: "team"
  defp required_plan(_), do: "pro"

  defp upgrade_message(user) do
    if user.plan == "trial" and trial_expired?(user) do
      "Your trial has ended. Upgrade to continue reading for you."
    else
      "This feature requires a Pro subscription."
    end
  end
end

