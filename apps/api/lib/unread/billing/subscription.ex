defmodule Unread.Billing.Subscription do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "subscriptions" do
    field :stripe_subscription_id, :string
    field :stripe_price_id, :string
    field :stripe_status, :string
    field :current_period_start, :utc_datetime
    field :current_period_end, :utc_datetime
    field :cancel_at_period_end, :boolean, default: false
    field :canceled_at, :utc_datetime

    belongs_to :user, Unread.Accounts.User
    belongs_to :team, Unread.Accounts.Team

    timestamps(type: :utc_datetime)
  end

  @required_fields [
    :stripe_subscription_id,
    :stripe_price_id,
    :stripe_status,
    :current_period_start,
    :current_period_end
  ]
  @optional_fields [:cancel_at_period_end, :canceled_at, :user_id, :team_id]

  def changeset(subscription, attrs) do
    subscription
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:stripe_subscription_id)
  end
end

