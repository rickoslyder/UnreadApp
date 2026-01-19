defmodule Unread.Repo.Migrations.CreateCaptures do
  use Ecto.Migration

  def change do
    create table(:captures, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, type: :binary_id, on_delete: :delete_all), null: false
      add :url, :text, null: false
      add :canonical_url, :text, null: false
      add :title, :text
      add :content, :text
      add :content_hash, :text
      add :content_type, :text, default: "article"
      add :favicon_url, :text
      add :summary, :text
      add :summary_model, :text
      add :summary_confidence, :float
      add :key_quotes, {:array, :text}
      add :category, :text
      add :embedding, :vector, size: 1024
      add :word_count, :integer
      add :estimated_read_time, :integer
      add :urgent, :boolean, default: false
      add :processed_at, :utc_datetime
      add :digested_at, :utc_datetime
      add :archived_at, :utc_datetime
      add :resurfaced_at, :utc_datetime
      timestamps(type: :utc_datetime)
    end

    create index(:captures, [:user_id, :inserted_at])
    create index(:captures, [:canonical_url])
    create index(:captures, [:user_id], where: "processed_at IS NULL", name: :idx_captures_user_unprocessed)
    create index(:captures, [:user_id], where: "digested_at IS NULL AND processed_at IS NOT NULL", name: :idx_captures_user_undigested)
    execute "CREATE INDEX IF NOT EXISTS idx_captures_embedding ON captures USING ivfflat (embedding vector_cosine_ops) WITH (lists = 100)"
    create index(:captures, [:content_hash], where: "content_hash IS NOT NULL")
  end
end

