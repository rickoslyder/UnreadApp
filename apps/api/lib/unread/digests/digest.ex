defmodule Unread.Digests.Digest do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "digests" do
    field :groups, :map
    field :item_count, :integer
    field :scheduled_for, :utc_datetime
    field :sent_at, :utc_datetime
    field :resend_message_id, :string
    field :opened_at, :utc_datetime
    field :clicked_capture_ids, {:array, :binary_id}
    field :time_saved_minutes, :integer

    belongs_to :user, Unread.Accounts.User
    belongs_to :top_story, Unread.Captures.Capture, foreign_key: :top_story_id

    timestamps(type: :utc_datetime, updated_at: false)
  end

  @required_fields [:user_id, :groups, :item_count, :scheduled_for]
  @optional_fields [:top_story_id, :sent_at, :resend_message_id, :opened_at, :clicked_capture_ids, :time_saved_minutes]

  def changeset(digest, attrs) do
    digest
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
  end
end

