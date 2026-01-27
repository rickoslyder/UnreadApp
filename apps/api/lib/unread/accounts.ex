defmodule Unread.Accounts do
  import Ecto.Query

  alias Unread.Repo
  alias Unread.Accounts.{User, Team, TeamMembership}

  def list_users do
    Repo.all(User)
  end

  def list_digest_users do
    now = DateTime.utc_now()

    User
    |> where([u], u.digest_enabled == true)
    |> where(
      [u],
      u.plan in ["pro", "team"] or
        (u.plan == "trial" and not is_nil(u.trial_ends_at) and u.trial_ends_at > ^now)
    )
    |> Repo.all()
  end

  def get_user!(id), do: Repo.get!(User, id)

  def get_user(id), do: Repo.get(User, id)

  def get_user_by_email(email) do
    Repo.get_by(User, email: String.downcase(email))
  end

  def create_user(attrs) do
    %User{}
    |> User.changeset(attrs)
    |> Repo.insert()
  end

  def update_user(%User{} = user, attrs) do
    user
    |> User.changeset(attrs)
    |> Repo.update()
  end

  def list_teams do
    Repo.all(Team)
  end

  def get_team!(id), do: Repo.get!(Team, id)

  def create_team(attrs) do
    %Team{}
    |> Team.changeset(attrs)
    |> Repo.insert()
  end

  def add_team_member(%Team{} = team, %User{} = user, role \\ "member") do
    %TeamMembership{}
    |> TeamMembership.changeset(%{team_id: team.id, user_id: user.id, role: role})
    |> Repo.insert()
  end

  def list_team_members(team_id) do
    TeamMembership
    |> where([m], m.team_id == ^team_id)
    |> preload(:user)
    |> Repo.all()
  end
end

