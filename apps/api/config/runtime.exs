import Config

database_url = System.get_env("DATABASE_URL")
pool_size = String.to_integer(System.get_env("POOL_SIZE") || "10")
ssl_enabled = String.downcase(System.get_env("DATABASE_SSL") || "true") == "true"

if database_url do
  config :unread, Unread.Repo,
    url: database_url,
    pool_size: pool_size,
    ssl: ssl_enabled
else
  if config_env() == :prod do
    raise "DATABASE_URL is required"
  end
end

secret_key_base =
  System.get_env("SECRET_KEY_BASE") ||
    (config_env() == :prod && raise "SECRET_KEY_BASE is required") ||
    "dev-secret-key"

host = System.get_env("PHX_HOST") || "localhost"
port = String.to_integer(System.get_env("PORT") || "4000")

config :unread, UnreadWeb.Endpoint,
  url: [host: host, port: 443, scheme: "https"],
  http: [ip: {0, 0, 0, 0}, port: port],
  secret_key_base: secret_key_base

config :unread, Unread.Guardian,
  secret_key: System.get_env("JWT_SECRET") || "dev-secret"

config :unread, Unread.Mailer,
  api_key: System.get_env("RESEND_API_KEY"),
  from_email: System.get_env("FROM_EMAIL") || "digest@tryunread.com"

config :unread, Unread.Processing.AnthropicClient,
  api_key: System.get_env("CLAUDE_CODE_OAUTH_TOKEN") || System.get_env("ANTHROPIC_API_KEY")

config :unread, Unread.Processing.VoyageClient,
  api_key: System.get_env("VOYAGE_API_KEY")

config :unread, UnreadWeb.Auth.GoogleOAuth,
  client_id: System.get_env("GOOGLE_CLIENT_ID"),
  client_secret: System.get_env("GOOGLE_CLIENT_SECRET"),
  redirect_uri: System.get_env("GOOGLE_REDIRECT_URI")

config :unread, Unread.Billing.Stripe,
  secret_key: System.get_env("STRIPE_SECRET_KEY"),
  webhook_secret: System.get_env("STRIPE_WEBHOOK_SECRET"),
  price_pro_monthly: System.get_env("STRIPE_PRICE_PRO_MONTHLY"),
  price_pro_annual: System.get_env("STRIPE_PRICE_PRO_ANNUAL"),
  price_team_monthly: System.get_env("STRIPE_PRICE_TEAM_MONTHLY"),
  price_team_annual: System.get_env("STRIPE_PRICE_TEAM_ANNUAL")

config :stripity_stripe, api_key: System.get_env("STRIPE_SECRET_KEY")

config :hammer,
  backend: {Hammer.Backend.Redis, [expiry_ms: 60_000 * 60 * 24, redix_conn: :hammer_redis]}

oban_queues = System.get_env("OBAN_QUEUES") || "default,5;processing,10;digests,3;emails,3"

queues =
  oban_queues
  |> String.split(";", trim: true)
  |> Enum.map(fn entry ->
    case String.split(entry, ",") do
      [name, count] ->
        {String.to_atom(name), String.to_integer(count)}

      _ ->
        nil
    end
  end)
  |> Enum.reject(&is_nil/1)

config :unread, Oban,
  queues: queues

