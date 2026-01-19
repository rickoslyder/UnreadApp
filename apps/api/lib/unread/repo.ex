defmodule Unread.Repo do
  use Ecto.Repo,
    otp_app: :unread,
    adapter: Ecto.Adapters.Postgres
end

