import Config

# SQLite admite un solo escritor a la vez: los tests se ejecutan con async: false.
config :vacacionometro, Vacacionometro.Repo,
  database: Path.expand("../vacacionometro_test.db", __DIR__),
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

config :vacacionometro, VacacionometroWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "test-8b7a6c5d4e3f2a1b0c9d8e7f6a5b4c3d2e1f0a9b8c7d6e5f4a3b2c1d0e9f8a7b6",
  server: false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime
