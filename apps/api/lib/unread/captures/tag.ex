defmodule Unread.Captures.Tag do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "tags" do
    field :name, :string
    field :color, :string

    belongs_to :user, Unread.Accounts.User
    belongs_to :team, Unread.Accounts.Team
    many_to_many :captures, Unread.Captures.Capture, join_through: "captures_tags"

    timestamps(type: :utc_datetime, updated_at: false)
  end

  @required_fields [:name]
  @optional_fields [:color, :user_id, :team_id]

  def changeset(tag, attrs) do
    tag
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:name, name: :tags_user_id_name_index)
    |> unique_constraint(:name, name: :tags_team_id_name_index)
  end
end

