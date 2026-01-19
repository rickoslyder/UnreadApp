defmodule Unread.Accounts.Auth do
  import Ecto.Query

  alias Unread.Repo
  alias Unread.Accounts.{User, UserToken}

  @session_validity_days 30
  @api_token_validity_days 365

  def authenticate_by_password(email, password) do
    user = Repo.get_by(User, email: String.downcase(email))

    cond do
      user && Bcrypt.verify_pass(password, user.password_hash) ->
        {:ok, user}

      user ->
        {:error, :invalid_credentials}

      true ->
        Bcrypt.no_user_verify()
        {:error, :invalid_credentials}
    end
  end

  def create_session(%User{} = user) do
    create_token(user, "session", @session_validity_days)
  end

  def create_api_token(%User{} = user) do
    create_token(user, "api", @api_token_validity_days)
  end

  def validate_token(token, type) do
    hashed = hash_token(token)
    type = to_string(type)

    case Repo.get_by(UserToken, token: hashed, type: type) do
      %UserToken{expires_at: nil, user_id: user_id} ->
        {:ok, Repo.get!(User, user_id)}

      %UserToken{expires_at: expires_at, user_id: user_id} ->
        if DateTime.compare(expires_at, DateTime.utc_now()) == :gt do
          {:ok, Repo.get!(User, user_id)}
        else
          {:error, :expired}
        end

      nil ->
        {:error, :invalid}
    end
  end

  def delete_token(token) do
    hashed = hash_token(token)
    from(t in UserToken, where: t.token == ^hashed) |> Repo.delete_all()
  end

  defp create_token(user, type, validity_days) do
    token = :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)
    expires_at = DateTime.add(DateTime.utc_now(), validity_days, :day)

    %UserToken{}
    |> UserToken.changeset(%{
      user_id: user.id,
      token: hash_token(token),
      type: type,
      expires_at: expires_at
    })
    |> Repo.insert()
    |> case do
      {:ok, _} -> {:ok, token}
      error -> error
    end
  end

  defp hash_token(token) do
    :crypto.hash(:sha256, token) |> Base.encode64()
  end
end

