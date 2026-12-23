defmodule VacacionometroWeb.EmpleadoJSON do
  alias Vacacionometro.Ausencias.Empleado

  def index(%{empleados: empleados}), do: %{data: Enum.map(empleados, &data/1)}

  def show(%{empleado: empleado}), do: %{data: data(empleado)}

  def saldo(%{saldo: saldo}), do: %{data: saldo}

  defp data(%Empleado{} = empleado) do
    %{
      id: empleado.id,
      nombre: empleado.nombre,
      email: empleado.email,
      dias_anuales: empleado.dias_anuales
    }
  end
end
