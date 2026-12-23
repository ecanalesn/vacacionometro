defmodule VacacionometroWeb.Fechas do
  @moduledoc """
  Fechas en español para la interfaz.
  """

  @meses ~w(enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre)
  @cortos ~w(ene feb mar abr may jun jul ago sep oct nov dic)
  @dias ~w(L M X J V S D)

  @doc """
      iex> VacacionometroWeb.Fechas.mes(~D[2027-03-01])
      "Marzo de 2027"
  """
  def mes(%Date{} = fecha) do
    "#{@meses |> Enum.at(fecha.month - 1) |> String.capitalize()} de #{fecha.year}"
  end

  @doc """
  Intervalo de fechas del mismo año, sin repetir lo que comparten.

      iex> VacacionometroWeb.Fechas.rango(~D[2027-03-01], ~D[2027-03-05])
      "1–5 mar 2027"

      iex> VacacionometroWeb.Fechas.rango(~D[2027-03-29], ~D[2027-04-02])
      "29 mar – 2 abr 2027"

      iex> VacacionometroWeb.Fechas.rango(~D[2027-03-01], ~D[2027-03-01])
      "1 mar 2027"
  """
  def rango(%Date{} = dia, dia), do: "#{corta(dia)} #{dia.year}"

  def rango(%Date{year: a, month: m} = inicio, %Date{year: a, month: m} = fin) do
    "#{inicio.day}–#{corta(fin)} #{a}"
  end

  def rango(%Date{} = inicio, %Date{} = fin) do
    "#{corta(inicio)} – #{corta(fin)} #{fin.year}"
  end

  @doc "Inicial del día de la semana, de lunes (L) a domingo (D)."
  def inicial(%Date{} = fecha), do: Enum.at(@dias, Date.day_of_week(fecha) - 1)

  defp corta(fecha), do: "#{fecha.day} #{Enum.at(@cortos, fecha.month - 1)}"
end
