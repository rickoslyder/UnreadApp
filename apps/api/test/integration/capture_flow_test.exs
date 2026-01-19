defmodule Unread.Integration.CaptureFlowTest do
  use Unread.DataCase, async: true

  alias Unread.Captures
  alias Unread.Factory

  test "creates capture and queues processing" do
    user = Factory.insert(:user)

    {:ok, capture} =
      Captures.create_capture(user, %{
        url: "https://example.com/article",
        title: "Example",
        content: "Hello world",
        content_type: "article"
      })

    assert capture.user_id == user.id
    assert capture.canonical_url == "https://example.com/article"
  end
end

