import Config

config :unread, Unread.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "unread_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10

config :unread, UnreadWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "test-secret-key",
  server: false

config :logger, level: :warning

