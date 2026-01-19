defmodule Unread.Accounts.UserToken do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "user_tokens" do
    field :token, :string
    field :type, :string
    field :expires_at, :utc_datetime

    belongs_to :user, Unread.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  @required_fields [:user_id, :token, :type]
  @optional_fields [:expires_at]

  def changeset(token, attrs) do
    token
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:token)
  end
end

