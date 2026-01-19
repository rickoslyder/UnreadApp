defmodule Unread.Captures.Capture do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "captures" do
    field :url, :string
    field :canonical_url, :string
    field :title, :string
    field :content, :string
    field :content_hash, :string
    field :content_type, :string, default: "article"
    field :favicon_url, :string
    field :summary, :string
    field :summary_model, :string
    field :summary_confidence, :float
    field :key_quotes, {:array, :string}
    field :category, :string
    field :embedding, Pgvector.Ecto.Vector
    field :word_count, :integer
    field :estimated_read_time, :integer
    field :urgent, :boolean, default: false
    field :processed_at, :utc_datetime
    field :digested_at, :utc_datetime
    field :archived_at, :utc_datetime
    field :resurfaced_at, :utc_datetime

    belongs_to :user, Unread.Accounts.User
    many_to_many :tags, Unread.Captures.Tag, join_through: "captures_tags", on_replace: :delete

    timestamps(type: :utc_datetime)
  end

  @required_fields [:user_id, :url, :canonical_url]
  @optional_fields [
    :title,
    :content,
    :content_hash,
    :content_type,
    :favicon_url,
    :summary,
    :summary_model,
    :summary_confidence,
    :key_quotes,
    :category,
    :embedding,
    :word_count,
    :estimated_read_time,
    :urgent,
    :processed_at,
    :digested_at,
    :archived_at,
    :resurfaced_at
  ]

  def changeset(capture, attrs) do
    capture
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> validate_inclusion(:content_type, ["article", "code", "thread", "image", "unknown"])
  end
end

