defmodule Unread.Application do
  @moduledoc false

  use Application

  def start(_type, _args) do
    children = [
      UnreadWeb.Telemetry,
      Unread.Repo,
      {Phoenix.PubSub, name: Unread.PubSub},
      {Finch, name: Unread.Finch},
      redis_child_spec(),
      {Oban, oban_config()},
      UnreadWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: Unread.Supervisor]
    Supervisor.start_link(children, opts)
  end

  def config_change(changed, _new, removed) do
    UnreadWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp oban_config do
    Application.fetch_env!(:unread, Oban)
  end

  defp redis_child_spec do
    redis_url = System.get_env("REDIS_URL") || "redis://localhost:6379"
    uri = URI.parse(redis_url)

    opts =
      [name: :hammer_redis, host: uri.host, port: uri.port || 6379]
      |> maybe_put_password(uri.userinfo)

    {Redix, opts}
  end

  defp maybe_put_password(opts, nil), do: opts

  defp maybe_put_password(opts, userinfo) do
    case String.split(userinfo, ":", parts: 2) do
      [_user, pass] -> Keyword.put(opts, :password, pass)
      [pass] -> Keyword.put(opts, :password, pass)
    end
  end
end

