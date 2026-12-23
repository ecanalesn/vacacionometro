defmodule Vacacionometro.Ausencias.Solicitud do
  use Ecto.Schema
  import Ecto.Changeset

  alias Vacacionometro.Ausencias.{Calendario, Empleado}

  @tipos ~w(vacaciones asuntos_propios baja_medica)
  @estados ~w(pendiente aprobada rechazada)

  schema "solicitudes" do
    field :tipo, :string
    field :fecha_inicio, :date
    field :fecha_fin, :date
    field :dias, :integer
    field :estado, :string, default: "pendiente"
    field :motivo, :string

    belongs_to :empleado, Empleado

    timestamps(type: :utc_datetime)
  end

  def tipos, do: @tipos
  def estados, do: @estados

  @doc """
  Changeset de creación. El estado no se acepta desde fuera (siempre empieza
  en "pendiente") y los días se calculan a partir de las fechas.
  """
  def changeset(solicitud, attrs) do
    solicitud
    |> cast(attrs, [:empleado_id, :tipo, :fecha_inicio, :fecha_fin, :motivo])
    |> validate_required([:empleado_id, :tipo, :fecha_inicio, :fecha_fin])
    |> validate_inclusion(:tipo, @tipos)
    |> validate_length(:motivo, max: 500)
    |> validar_fechas()
    |> calcular_dias()
  end

  defp validar_fechas(changeset) do
    inicio = get_field(changeset, :fecha_inicio)
    fin = get_field(changeset, :fecha_fin)

    cond do
      is_nil(inicio) or is_nil(fin) ->
        changeset

      Date.compare(fin, inicio) == :lt ->
        add_error(changeset, :fecha_fin, "no puede ser anterior a la fecha de inicio")

      fin.year != inicio.year ->
        add_error(changeset, :fecha_fin, "debe ser del mismo año que la fecha de inicio")

      true ->
        changeset
    end
  end

  defp calcular_dias(%Ecto.Changeset{valid?: true} = changeset) do
    dias =
      Calendario.dias_laborables(
        get_field(changeset, :fecha_inicio),
        get_field(changeset, :fecha_fin)
      )

    if dias == 0 do
      add_error(changeset, :fecha_inicio, "el periodo no incluye ningún día laborable")
    else
      put_change(changeset, :dias, dias)
    end
  end

  defp calcular_dias(changeset), do: changeset
end
