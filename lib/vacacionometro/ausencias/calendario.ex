defmodule Vacacionometro.Ausencias.Calendario do
  @moduledoc """
  Cálculo de días laborables. Se consideran laborables de lunes a viernes.
  """

  @doc """
  Indica si una fecha es laborable (de lunes a viernes).

      iex> Vacacionometro.Ausencias.Calendario.laborable?(~D[2027-03-01])
      true

      iex> Vacacionometro.Ausencias.Calendario.laborable?(~D[2027-03-06])
      false
  """
  @spec laborable?(Date.t()) :: boolean()
  def laborable?(%Date{} = fecha), do: Date.day_of_week(fecha) in 1..5

  @doc """
  Cuenta los días laborables entre dos fechas, ambas incluidas.
  Devuelve 0 si la fecha de fin es anterior a la de inicio.

      iex> Vacacionometro.Ausencias.Calendario.dias_laborables(~D[2027-03-01], ~D[2027-03-07])
      5
  """
  @spec dias_laborables(Date.t(), Date.t()) :: non_neg_integer()
  def dias_laborables(%Date{} = inicio, %Date{} = fin) do
    if Date.compare(fin, inicio) == :lt do
      0
    else
      inicio
      |> Date.range(fin)
      |> Enum.count(&laborable?/1)
    end
  end
end
