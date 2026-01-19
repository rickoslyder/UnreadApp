defmodule Unread.Repo.Migrations.CreateDigests do
  use Ecto.Migration

  def change do
    create table(:digests, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all), null: false
      add :top_story_id, references(:captures, type: :binary_id, on_delete: :nilify_all)
      add :groups, :map, null: false
      add :item_count, :integer, null: false
      add :scheduled_for, :utc_datetime, null: false
      add :sent_at, :utc_datetime
      add :resend_message_id, :text
      add :opened_at, :utc_datetime
      add :clicked_capture_ids, {:array, :binary_id}
      add :time_saved_minutes, :integer
      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:digests, [:user_id, :sent_at])
    create index(:digests, [:scheduled_for], where: "sent_at IS NULL")
  end
end

