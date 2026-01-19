defmodule Unread.Guardian do
  use Guardian, otp_app: :unread

  alias Unread.Accounts
  alias Unread.Accounts.User

  @impl true
  def subject_for_token(%User{id: id}, _claims) do
    {:ok, to_string(id)}
  end

  @impl true
  def resource_from_claims(%{"sub" => id}) do
    case Accounts.get_user(id) do
      nil -> {:error, :not_found}
      user -> {:ok, user}
    end
  end
end

