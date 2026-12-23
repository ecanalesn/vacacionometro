defmodule VacacionometroWeb.SolicitudJSON do
  alias Vacacionometro.Ausencias.Solicitud

  def index(%{solicitudes: solicitudes}), do: %{data: Enum.map(solicitudes, &data/1)}

  def show(%{solicitud: solicitud}), do: %{data: data(solicitud)}

  defp data(%Solicitud{} = solicitud) do
    %{
      id: solicitud.id,
      empleado_id: solicitud.empleado_id,
      tipo: solicitud.tipo,
      fecha_inicio: solicitud.fecha_inicio,
      fecha_fin: solicitud.fecha_fin,
      dias: solicitud.dias,
      estado: solicitud.estado,
      motivo: solicitud.motivo
    }
  end
end
