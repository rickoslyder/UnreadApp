import Config

config :unread, Unread.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "unread_dev",
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

config :unread, UnreadWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "dev-secret-key",
  watchers: []

config :unread, dev_routes: true

config :logger, level: :debug

