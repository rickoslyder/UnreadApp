defmodule Unread.Analytics.Event do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "analytics_events" do
    field :event_name, :string
    field :properties, :map, default: %{}
    field :session_id, :string
    field :device_type, :string
    field :source, :string

    belongs_to :user, Unread.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  @required_fields [:event_name]
  @optional_fields [:properties, :session_id, :device_type, :source, :user_id]

  def changeset(event, attrs) do
    event
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
  end
end

