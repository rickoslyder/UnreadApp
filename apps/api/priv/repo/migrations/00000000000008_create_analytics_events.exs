defmodule Unread.Repo.Migrations.CreateAnalyticsEvents do
  use Ecto.Migration

  def change do
    create table(:analytics_events, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, type: :binary_id, on_delete: :nilify_all)
      add :event_name, :text, null: false
      add :properties, :map, default: %{}
      add :session_id, :text
      add :device_type, :text
      add :source, :text
      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:analytics_events, [:user_id, :inserted_at])
    create index(:analytics_events, [:event_name, :inserted_at])
  end
end

