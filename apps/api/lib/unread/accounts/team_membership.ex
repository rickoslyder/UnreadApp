defmodule Unread.Accounts.TeamMembership do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "team_memberships" do
    field :role, :string, default: "member"

    belongs_to :team, Unread.Accounts.Team
    belongs_to :user, Unread.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  @required_fields [:team_id, :user_id]
  @optional_fields [:role]

  def changeset(membership, attrs) do
    membership
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> validate_inclusion(:role, ["admin", "member"])
    |> unique_constraint([:team_id, :user_id])
  end
end

