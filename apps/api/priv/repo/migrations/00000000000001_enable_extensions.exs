defmodule Unread.Repo.Migrations.EnableExtensions do
  use Ecto.Migration

  def change do
    execute "CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\""
    execute "CREATE EXTENSION IF NOT EXISTS \"pgcrypto\""
    execute "CREATE EXTENSION IF NOT EXISTS \"vector\""
    execute "CREATE EXTENSION IF NOT EXISTS \"pg_trgm\""
  end
end

