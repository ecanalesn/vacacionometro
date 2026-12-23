defmodule VacacionometroWeb.SolicitudController do
  use VacacionometroWeb, :controller

  alias Vacacionometro.Ausencias

  action_fallback VacacionometroWeb.FallbackController

  def index(conn, params) do
    filtros = Map.take(params, ["estado", "empleado_id"])
    render(conn, :index, solicitudes: Ausencias.list_solicitudes(filtros))
  end

  def create(conn, %{"solicitud" => params}) do
    with {:ok, solicitud} <- Ausencias.create_solicitud(params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", "/api/solicitudes/#{solicitud.id}")
      |> render(:show, solicitud: solicitud)
    end
  end

  def show(conn, %{"id" => id}) do
    with {:ok, solicitud} <- Ausencias.get_solicitud(id) do
      render(conn, :show, solicitud: solicitud)
    end
  end

  def aprobar(conn, %{"id" => id}) do
    with {:ok, solicitud} <- Ausencias.get_solicitud(id),
         {:ok, solicitud} <- Ausencias.aprobar_solicitud(solicitud) do
      render(conn, :show, solicitud: solicitud)
    end
  end

  def rechazar(conn, %{"id" => id}) do
    with {:ok, solicitud} <- Ausencias.get_solicitud(id),
         {:ok, solicitud} <- Ausencias.rechazar_solicitud(solicitud) do
      render(conn, :show, solicitud: solicitud)
    end
  end
end
