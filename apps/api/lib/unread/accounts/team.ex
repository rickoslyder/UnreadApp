defmodule Unread.Accounts.Team do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "teams" do
    field :name, :string
    field :slug, :string
    field :stripe_customer_id, :string
    field :stripe_subscription_id, :string
    field :seat_count, :integer, default: 0

    has_many :team_memberships, Unread.Accounts.TeamMembership
    has_many :tags, Unread.Captures.Tag

    timestamps(type: :utc_datetime)
  end

  @required_fields [:name, :slug]
  @optional_fields [:stripe_customer_id, :stripe_subscription_id, :seat_count]

  def changeset(team, attrs) do
    team
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:slug)
    |> unique_constraint(:stripe_customer_id)
    |> unique_constraint(:stripe_subscription_id)
  end
end

