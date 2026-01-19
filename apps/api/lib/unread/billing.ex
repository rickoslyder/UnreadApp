defmodule Unread.Billing do
  alias Unread.Repo
  alias Unread.Billing.{Subscription, StripeClient}
  alias Unread.Accounts.User

  @free_features [:capture_create, :capture_list]
  @pro_features [:digest_access, :search, :archive, :tags]
  @team_features [:shared_tags, :team_digest, :admin_dashboard]

  def get_subscription_by_stripe_id(stripe_id) do
    Repo.get_by(Subscription, stripe_subscription_id: stripe_id)
  end

  def create_subscription(attrs) do
    %Subscription{}
    |> Subscription.changeset(attrs)
    |> Repo.insert()
  end

  def update_subscription(%Subscription{} = subscription, attrs) do
    subscription
    |> Subscription.changeset(attrs)
    |> Repo.update()
  end

  def cancel_subscription(%Subscription{} = subscription, canceled_at \\ DateTime.utc_now()) do
    update_subscription(subscription, %{stripe_status: "canceled", canceled_at: canceled_at})
  end

  def set_user_plan(%User{} = user, plan) do
    user
    |> User.changeset(%{plan: plan})
    |> Repo.update()
  end

  def feature_allowed?(%User{} = user, feature) do
    cond do
      feature in @free_features -> true
      user.plan == "trial" and not trial_expired?(user) -> true
      user.plan in ["pro", "team"] and feature in @pro_features -> true
      user.plan == "team" and feature in @team_features -> true
      true -> false
    end
  end

  def trial_expired?(%User{} = user) do
    case user.trial_ends_at do
      nil -> true
      ends_at -> DateTime.compare(ends_at, DateTime.utc_now()) == :lt
    end
  end

  def create_checkout_session(%User{} = user, price_key) do
    price_id = price_id(price_key)
    StripeClient.create_checkout_session(user, price_id)
  end

  def create_portal_session(%User{} = user) do
    StripeClient.create_portal_session(user)
  end

  def handle_checkout_completed(%{"subscription_id" => subscription_id, "customer_id" => customer_id, "user_id" => user_id}) do
    user = Repo.get!(User, user_id)
    {:ok, stripe_sub} = Stripe.Subscription.retrieve(subscription_id)

    %Subscription{}
    |> Subscription.changeset(%{
      user_id: user.id,
      stripe_subscription_id: subscription_id,
      stripe_price_id: stripe_sub.items.data |> List.first() |> Map.get(:price) |> Map.get(:id),
      stripe_status: stripe_sub.status,
      current_period_start: DateTime.from_unix!(stripe_sub.current_period_start),
      current_period_end: DateTime.from_unix!(stripe_sub.current_period_end)
    })
    |> Repo.insert!()

    user
    |> User.changeset(%{
      plan: determine_plan(stripe_sub),
      stripe_customer_id: customer_id
    })
    |> Repo.update!()
  end

  def handle_subscription_updated(%{"subscription_id" => subscription_id} = params) do
    subscription = Repo.get_by!(Subscription, stripe_subscription_id: subscription_id)

    update_subscription(subscription, %{
      stripe_status: params["status"],
      current_period_start: DateTime.from_unix!(params["current_period_start"]),
      current_period_end: DateTime.from_unix!(params["current_period_end"]),
      cancel_at_period_end: params["cancel_at_period_end"]
    })
  end

  def handle_subscription_deleted(%{"subscription_id" => subscription_id}) do
    subscription = Repo.get_by!(Subscription, stripe_subscription_id: subscription_id)
    cancel_subscription(subscription)
  end

  def handle_payment_failed(%{"customer_id" => _customer_id}), do: :ok

  defp price_id(:pro_monthly), do: stripe_config(:price_pro_monthly)
  defp price_id(:pro_annual), do: stripe_config(:price_pro_annual)
  defp price_id(:team_monthly), do: stripe_config(:price_team_monthly)
  defp price_id(:team_annual), do: stripe_config(:price_team_annual)

  defp stripe_config(key) do
    Application.fetch_env!(:unread, Unread.Billing.Stripe) |> Keyword.fetch!(key)
  end

  defp determine_plan(stripe_sub) do
    price_id = stripe_sub.items.data |> List.first() |> Map.get(:price) |> Map.get(:id)

    team_prices = [
      stripe_config(:price_team_monthly),
      stripe_config(:price_team_annual)
    ]

    if price_id in team_prices, do: "team", else: "pro"
  end
end

