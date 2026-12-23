defmodule VacacionometroWeb.Router do
  use VacacionometroWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/api", VacacionometroWeb do
    pipe_through :api

    resources "/empleados", EmpleadoController, only: [:index, :show, :create]
    get "/empleados/:id/saldo", EmpleadoController, :saldo

    resources "/solicitudes", SolicitudController, only: [:index, :show, :create]
    patch "/solicitudes/:id/aprobar", SolicitudController, :aprobar
    patch "/solicitudes/:id/rechazar", SolicitudController, :rechazar
  end
end
