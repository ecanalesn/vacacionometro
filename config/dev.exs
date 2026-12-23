import Config

config :vacacionometro, Vacacionometro.Repo,
  database: Path.expand("../vacacionometro_dev.db", __DIR__),
  pool_size: 5,
  stacktrace: true,
  show_sensitive_data_on_connection_error: true

config :vacacionometro, VacacionometroWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "dev-3f9c1a7e5b2d4c8a9e6f0b1d2c3a4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2"

config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime
