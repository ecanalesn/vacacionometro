import Config

if System.get_env("PHX_SERVER") do
  config :vacacionometro, VacacionometroWeb.Endpoint, server: true
end

if config_env() == :prod do
  database_path =
    System.get_env("DATABASE_PATH") ||
      raise "Falta la variable de entorno DATABASE_PATH (p. ej. /data/vacacionometro.db)"

  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise "Falta la variable de entorno SECRET_KEY_BASE (genérala con: mix phx.gen.secret)"

  host = System.get_env("PHX_HOST") || "localhost"
  port = String.to_integer(System.get_env("PORT") || "4000")

  config :vacacionometro, Vacacionometro.Repo,
    database: database_path,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "5")

  config :vacacionometro, VacacionometroWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}, port: port],
    secret_key_base: secret_key_base
end
