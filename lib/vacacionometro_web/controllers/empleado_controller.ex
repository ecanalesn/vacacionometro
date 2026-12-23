defmodule VacacionometroWeb.EmpleadoController do
  use VacacionometroWeb, :controller

  alias Vacacionometro.Ausencias

  action_fallback VacacionometroWeb.FallbackController

  def index(conn, _params) do
    render(conn, :index, empleados: Ausencias.list_empleados())
  end

  def create(conn, %{"empleado" => params}) do
    with {:ok, empleado} <- Ausencias.create_empleado(params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", "/api/empleados/#{empleado.id}")
      |> render(:show, empleado: empleado)
    end
  end

  def show(conn, %{"id" => id}) do
    with {:ok, empleado} <- Ausencias.get_empleado(id) do
      render(conn, :show, empleado: empleado)
    end
  end

  def saldo(conn, %{"id" => id} = params) do
    with {:ok, empleado} <- Ausencias.get_empleado(id),
         {:ok, anio} <- parse_anio(params["anio"]) do
      render(conn, :saldo, saldo: Ausencias.saldo(empleado, anio))
    end
  end

  defp parse_anio(nil), do: {:ok, Date.utc_today().year}

  defp parse_anio(anio) do
    case Integer.parse(anio) do
      {n, ""} when n in 1900..2999 -> {:ok, n}
      _ -> {:error, :bad_request}
    end
  end
end
