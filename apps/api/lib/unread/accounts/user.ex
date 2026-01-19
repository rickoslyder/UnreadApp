defmodule Unread.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "users" do
    field :email, :string
    field :email_verified_at, :utc_datetime
    field :password_hash, :string
    field :name, :string
    field :digest_time, :time, default: ~T[06:00:00]
    field :timezone, :string, default: "UTC"
    field :digest_enabled, :boolean, default: true
    field :weekend_digest, :boolean, default: false
    field :plan, :string, default: "trial"
    field :trial_ends_at, :utc_datetime
    field :stripe_customer_id, :string
    field :google_id, :string
    field :onboarding_completed_at, :utc_datetime
    field :last_capture_at, :utc_datetime
    field :last_digest_opened_at, :utc_datetime

    has_many :captures, Unread.Captures.Capture
    has_many :digests, Unread.Digests.Digest
    has_many :team_memberships, Unread.Accounts.TeamMembership

    timestamps(type: :utc_datetime)
  end

  @required_fields [:email]
  @optional_fields [
    :email_verified_at,
    :password_hash,
    :name,
    :digest_time,
    :timezone,
    :digest_enabled,
    :weekend_digest,
    :plan,
    :trial_ends_at,
    :stripe_customer_id,
    :google_id,
    :onboarding_completed_at,
    :last_capture_at,
    :last_digest_opened_at
  ]

  def changeset(user, attrs) do
    user
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> update_change(:email, &String.downcase/1)
    |> validate_format(:email, ~r/@/)
    |> validate_inclusion(:plan, ["trial", "free", "pro", "team"])
    |> unique_constraint(:email)
    |> unique_constraint(:stripe_customer_id)
    |> unique_constraint(:google_id)
  end
end

