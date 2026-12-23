import Config

config :vacacionometro,
  ecto_repos: [Vacacionometro.Repo],
  generators: [timestamp_type: :utc_datetime]

config :vacacionometro, VacacionometroWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: VacacionometroWeb.ErrorJSON, html: VacacionometroWeb.ErrorHTML],
    layout: false
  ],
  pubsub_server: Vacacionometro.PubSub,
  live_view: [signing_salt: "kV3nQ8sTzB1x"]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"
