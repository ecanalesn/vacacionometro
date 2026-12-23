defmodule VacacionometroWeb.Router do
  use VacacionometroWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {VacacionometroWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", VacacionometroWeb do
    pipe_through :browser

    live_session :web do
      live "/", CuadranteLive
      live "/solicitudes", SolicitudesLive, :index
      live "/solicitudes/nueva", SolicitudesLive, :nueva
      live "/empleados", EmpleadosLive, :index
      live "/empleados/nuevo", EmpleadosLive, :nuevo
    end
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
