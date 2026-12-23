defmodule Vacacionometro.Repo do
  use Ecto.Repo,
    otp_app: :vacacionometro,
    adapter: Ecto.Adapters.SQLite3
end
