defmodule Unread.Repo.Migrations.CreateTeams do
  use Ecto.Migration

  def change do
    create table(:teams, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :text, null: false
      add :slug, :text, null: false
      add :stripe_customer_id, :text
      add :stripe_subscription_id, :text
      add :seat_count, :integer, default: 0
      timestamps(type: :utc_datetime)
    end

    create unique_index(:teams, [:slug])
    create unique_index(:teams, [:stripe_customer_id])
    create unique_index(:teams, [:stripe_subscription_id])

    create table(:team_memberships, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :team_id, references(:teams, type: :binary_id, on_delete: :delete_all), null: false
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all), null: false
      add :role, :text, default: "member"
      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:team_memberships, [:team_id, :user_id])
    create index(:team_memberships, [:user_id])
    create index(:team_memberships, [:team_id])
  end
end

