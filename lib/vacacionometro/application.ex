defmodule Vacacionometro.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      Vacacionometro.Repo,
      # En una release no hay `mix ecto.migrate`: las migraciones van al arrancar.
      {Ecto.Migrator,
       repos: Application.fetch_env!(:vacacionometro, :ecto_repos),
       skip: is_nil(System.get_env("RELEASE_NAME"))},
      {Phoenix.PubSub, name: Vacacionometro.PubSub},
      Vacacionometro.Demo,
      VacacionometroWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: Vacacionometro.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    VacacionometroWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
