defmodule Unread.Release do
  @moduledoc """
  Release tasks for migrations on Fly.io.
  """

  def migrate do
    Application.load(:unread)

    for repo <- Application.fetch_env!(:unread, :ecto_repos) do
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true))
    end
  end
end

