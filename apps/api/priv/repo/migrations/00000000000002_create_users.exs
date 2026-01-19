defmodule Unread.Repo.Migrations.CreateUsers do
  use Ecto.Migration

  def change do
    create table(:users, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :email, :text, null: false
      add :email_verified_at, :utc_datetime
      add :password_hash, :text
      add :name, :text
      add :digest_time, :time, default: "06:00:00"
      add :timezone, :text, default: "UTC"
      add :digest_enabled, :boolean, default: true
      add :weekend_digest, :boolean, default: false
      add :plan, :text, default: "trial"
      add :trial_ends_at, :utc_datetime
      add :stripe_customer_id, :text
      add :google_id, :text
      add :onboarding_completed_at, :utc_datetime
      add :last_capture_at, :utc_datetime
      add :last_digest_opened_at, :utc_datetime
      timestamps(type: :utc_datetime)
    end

    create unique_index(:users, [:email])
    create unique_index(:users, [:stripe_customer_id])
    create unique_index(:users, [:google_id])
    create index(:users, [:timezone])
    create index(:users, [:plan])
  end
end

