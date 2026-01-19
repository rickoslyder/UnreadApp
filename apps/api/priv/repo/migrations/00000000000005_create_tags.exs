defmodule Unread.Repo.Migrations.CreateTags do
  use Ecto.Migration

  def change do
    create table(:tags, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all)
      add :team_id, references(:teams, type: :binary_id, on_delete: :delete_all)
      add :name, :text, null: false
      add :color, :text
      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:tags, [:user_id, :name])
    create unique_index(:tags, [:team_id, :name])

    create constraint(:tags, "tags_owner_check",
      check: "(user_id IS NOT NULL AND team_id IS NULL) OR (user_id IS NULL AND team_id IS NOT NULL)"
    )

    create table(:captures_tags, primary_key: false) do
      add :capture_id, references(:captures, type: :binary_id, on_delete: :delete_all), null: false
      add :tag_id, references(:tags, type: :binary_id, on_delete: :delete_all), null: false
    end

    create unique_index(:captures_tags, [:capture_id, :tag_id])
    create index(:captures_tags, [:tag_id])
  end
end

