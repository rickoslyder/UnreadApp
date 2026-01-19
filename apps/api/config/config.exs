import Config

config :unread,
  ecto_repos: [Unread.Repo],
  generators: [binary_id: true]

config :unread, Unread.Repo,
  migration_primary_key: [type: :binary_id],
  migration_foreign_key: [type: :binary_id]

config :unread, UnreadWeb.Endpoint,
  url: [host: "localhost"],
  render_errors: [
    formats: [html: UnreadWeb.ErrorHTML, json: UnreadWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: Unread.PubSub,
  live_view: [signing_salt: "unread-live-view"]

config :unread, Unread.Mailer, api_key: nil, from_email: "digest@tryunread.com"

config :unread, Oban,
  repo: Unread.Repo,
  plugins: [
    {Oban.Plugins.Cron,
     crontab: [
       {"*/15 * * * *", Unread.Workers.DigestSchedulerWorker},
       {"0 7 1 * *", Unread.Workers.ForgottenGemsWorker}
     ]},
    {Oban.Plugins.Pruner, max_age: 60 * 60 * 24 * 7}
  ],
  queues: [default: 5, processing: 10, digests: 3, emails: 3]

config :hammer,
  backend: {Hammer.Backend.Redis, [expiry_ms: 60_000 * 60 * 24, redix_conn: :hammer_redis]}

config :phoenix, :json_library, Jason

config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :elixir, :time_zone_database, Tzdata.TimeZoneDatabase

config :unread, UnreadWeb.Auth.GoogleOAuth,
  client_id: "",
  client_secret: "",
  redirect_uri: ""

config :unread, Unread.Guardian,
  issuer: "unread",
  secret_key: "dev-secret",
  ttl: {365, :days}

import_config "#{config_env()}.exs"

