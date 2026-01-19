defmodule Unread.Factory do
  use ExMachina.Ecto, repo: Unread.Repo

  def user_factory do
    %Unread.Accounts.User{
      email: sequence(:email, &"user#{&1}@example.com"),
      plan: "trial",
      digest_time: ~T[06:00:00],
      timezone: "UTC"
    }
  end

  def capture_factory do
    %Unread.Captures.Capture{
      user: build(:user),
      url: "https://example.com",
      canonical_url: "https://example.com",
      content_type: "article"
    }
  end

  def digest_factory do
    %Unread.Digests.Digest{
      user: build(:user),
      groups: [],
      item_count: 0,
      scheduled_for: DateTime.utc_now()
    }
  end
end

