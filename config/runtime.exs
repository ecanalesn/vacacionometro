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

  # Render genera claves aleatorias de 256 bits (44 caracteres) y Phoenix pide al
  # menos 64: se alargan con SHA-512. Las más cortas se dejan y Phoenix las rechaza.
  secret_key_base =
    if byte_size(secret_key_base) in 43..63 do
      Base.encode64(:crypto.hash(:sha512, secret_key_base))
    else
      secret_key_base
    end

  config :vacacionometro, :demo, System.get_env("DEMO") == "true"

  # RENDER_EXTERNAL_HOSTNAME lo define Render. Si el dominio no coincide, el
  # navegador no puede abrir la conexión en directo de LiveView.
  host = System.get_env("PHX_HOST") || System.get_env("RENDER_EXTERNAL_HOSTNAME") || "localhost"
  port = String.to_integer(System.get_env("PORT") || "4000")

  config :vacacionometro, Vacacionometro.Repo,
    database: database_path,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "5")

  config :vacacionometro, VacacionometroWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}, port: port],
    secret_key_base: secret_key_base
end
