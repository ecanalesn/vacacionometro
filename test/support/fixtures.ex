defmodule Vacacionometro.Fixtures do
  @moduledoc """
  Datos de prueba. Las fechas son fijas (2027) para que los tests no dependan
  del día en que se ejecutan. El 1 de marzo de 2027 es lunes.
  """

  alias Vacacionometro.Ausencias

  def empleado_fixture(attrs \\ %{}) do
    {:ok, empleado} =
      attrs
      |> Enum.into(%{
        nombre: "Ana García",
        email: "ana#{System.unique_integer([:positive])}@ejemplo.com",
        dias_anuales: 22
      })
      |> Ausencias.create_empleado()

    empleado
  end

  def solicitud_fixture(empleado, attrs \\ %{}) do
    {:ok, solicitud} =
      attrs
      |> Enum.into(%{
        empleado_id: empleado.id,
        tipo: "vacaciones",
        fecha_inicio: ~D[2027-03-01],
        fecha_fin: ~D[2027-03-05]
      })
      |> Ausencias.create_solicitud()

    solicitud
  end
end
