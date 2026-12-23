defmodule Vacacionometro.Ausencias do
  @moduledoc """
  Contexto de ausencias: empleados, solicitudes y saldo de vacaciones.

  Reglas de negocio:

    * La fecha de fin no puede ser anterior a la de inicio, y ambas deben
      ser del mismo año (el saldo se lleva por año natural).
    * Solo cuentan los días laborables (de lunes a viernes).
    * Un empleado no puede tener dos solicitudes pendientes o aprobadas que
      se solapen. Las rechazadas no bloquean.
    * Las vacaciones no pueden superar el saldo disponible del año. Las
      solicitudes pendientes reservan días, así que aprobar nunca deja el
      saldo en negativo.
    * Solo se puede aprobar o rechazar una solicitud pendiente.
  """

  import Ecto.Query, warn: false

  alias Vacacionometro.Repo
  alias Vacacionometro.Ausencias.{Empleado, Solicitud}

  @tema "ausencias"

  @doc """
  Suscribe el proceso actual a los cambios. Tras cada alta o revisión recibe
  `:ausencias_actualizadas`, venga el cambio de la web o de la API.
  """
  def subscribe, do: Phoenix.PubSub.subscribe(Vacacionometro.PubSub, @tema)

  defp avisar({:ok, _} = resultado) do
    Phoenix.PubSub.broadcast(Vacacionometro.PubSub, @tema, :ausencias_actualizadas)
    resultado
  end

  defp avisar(error), do: error

  ## Empleados

  def list_empleados do
    Repo.all(from e in Empleado, order_by: [asc: e.nombre, asc: e.id])
  end

  @spec get_empleado(term()) :: {:ok, %Empleado{}} | {:error, :not_found}
  def get_empleado(id) do
    with {:ok, id} <- parse_id(id),
         %Empleado{} = empleado <- Repo.get(Empleado, id) do
      {:ok, empleado}
    else
      _ -> {:error, :not_found}
    end
  end

  def create_empleado(attrs) do
    %Empleado{}
    |> Empleado.changeset(attrs)
    |> Repo.insert()
    |> avisar()
  end

  @doc """
  Saldo de vacaciones de un empleado en un año natural.

    * `dias_disfrutados`: vacaciones aprobadas.
    * `dias_pendientes`: vacaciones solicitadas que aún no se han revisado.
    * `dias_disponibles`: lo que puede pedir todavía.
  """
  def saldo(%Empleado{} = empleado, anio \\ Date.utc_today().year) do
    [empleado] |> saldos(anio) |> Map.fetch!(empleado.id)
  end

  @doc """
  Saldos de varios empleados en un año, como mapa `%{empleado_id => saldo}`.
  Hace una sola consulta, sea cual sea el número de empleados.
  """
  def saldos(empleados, anio) do
    ids = Enum.map(empleados, & &1.id)
    inicio = Date.new!(anio, 1, 1)
    fin = Date.new!(anio, 12, 31)

    totales =
      from(s in Solicitud,
        where:
          s.empleado_id in ^ids and s.tipo == "vacaciones" and
            s.estado in ["pendiente", "aprobada"] and
            s.fecha_inicio >= ^inicio and s.fecha_inicio <= ^fin,
        group_by: [s.empleado_id, s.estado],
        select: {{s.empleado_id, s.estado}, sum(s.dias)}
      )
      |> Repo.all()
      |> Map.new()

    Map.new(empleados, fn empleado ->
      disfrutados = Map.get(totales, {empleado.id, "aprobada"}, 0)
      pendientes = Map.get(totales, {empleado.id, "pendiente"}, 0)

      {empleado.id,
       %{
         empleado_id: empleado.id,
         anio: anio,
         dias_anuales: empleado.dias_anuales,
         dias_disfrutados: disfrutados,
         dias_pendientes: pendientes,
         dias_disponibles: empleado.dias_anuales - disfrutados - pendientes
       }}
    end)
  end

  ## Solicitudes

  @doc """
  Lista solicitudes. Filtros admitidos (claves en texto, tal como llegan en
  la query string): `"estado"` y `"empleado_id"`.
  """
  def list_solicitudes(filtros \\ %{}) do
    query = from s in Solicitud, order_by: [desc: s.fecha_inicio, desc: s.id]

    filtros
    |> Enum.reduce(query, &filtrar/2)
    |> Repo.all()
  end

  @doc """
  Solicitudes pendientes o aprobadas que tocan algún día entre dos fechas,
  ambas incluidas.
  """
  def list_ausencias_entre(%Date{} = inicio, %Date{} = fin) do
    Repo.all(
      from s in Solicitud,
        where:
          s.estado in ["pendiente", "aprobada"] and
            s.fecha_inicio <= ^fin and s.fecha_fin >= ^inicio,
        order_by: [asc: s.fecha_inicio, asc: s.id]
    )
  end

  defp filtrar({"estado", estado}, query) when is_binary(estado) do
    where(query, [s], s.estado == ^estado)
  end

  defp filtrar({"empleado_id", id}, query) do
    case parse_id(id) do
      {:ok, id} -> where(query, [s], s.empleado_id == ^id)
      :error -> where(query, [s], false)
    end
  end

  defp filtrar(_otro, query), do: query

  @spec get_solicitud(term()) :: {:ok, %Solicitud{}} | {:error, :not_found}
  def get_solicitud(id) do
    with {:ok, id} <- parse_id(id),
         %Solicitud{} = solicitud <- Repo.get(Solicitud, id) do
      {:ok, solicitud}
    else
      _ -> {:error, :not_found}
    end
  end

  @doc """
  Crea una solicitud en estado "pendiente" aplicando todas las reglas de
  negocio. Las comprobaciones contra la base de datos y la inserción se hacen
  en la misma transacción.
  """
  def create_solicitud(attrs) do
    Repo.transaction(fn ->
      %Solicitud{}
      |> Solicitud.changeset(attrs)
      |> validar_empleado()
      |> validar_solapamiento()
      |> validar_saldo()
      |> Repo.insert()
      |> case do
        {:ok, solicitud} -> solicitud
        {:error, changeset} -> Repo.rollback(changeset)
      end
    end)
    |> avisar()
  end

  def aprobar_solicitud(%Solicitud{} = solicitud), do: cambiar_estado(solicitud, "aprobada")
  def rechazar_solicitud(%Solicitud{} = solicitud), do: cambiar_estado(solicitud, "rechazada")

  # La condición `estado == "pendiente"` va en el propio UPDATE: si dos
  # peticiones llegan a la vez, solo una de ellas cambia la fila.
  defp cambiar_estado(%Solicitud{id: id}, nuevo_estado) do
    ahora = DateTime.utc_now() |> DateTime.truncate(:second)

    {filas, _} =
      from(s in Solicitud, where: s.id == ^id and s.estado == "pendiente")
      |> Repo.update_all(set: [estado: nuevo_estado, updated_at: ahora])

    case filas do
      1 -> avisar({:ok, Repo.get!(Solicitud, id)})
      0 -> {:error, :no_pendiente}
    end
  end

  ## Validaciones contra la base de datos

  defp validar_empleado(%Ecto.Changeset{valid?: false} = changeset), do: changeset

  defp validar_empleado(changeset) do
    empleado_id = Ecto.Changeset.get_field(changeset, :empleado_id)

    if Repo.get(Empleado, empleado_id) do
      changeset
    else
      Ecto.Changeset.add_error(changeset, :empleado_id, "no existe")
    end
  end

  defp validar_solapamiento(%Ecto.Changeset{valid?: false} = changeset), do: changeset

  defp validar_solapamiento(changeset) do
    empleado_id = Ecto.Changeset.get_field(changeset, :empleado_id)
    inicio = Ecto.Changeset.get_field(changeset, :fecha_inicio)
    fin = Ecto.Changeset.get_field(changeset, :fecha_fin)

    solapa? =
      from(s in Solicitud,
        where:
          s.empleado_id == ^empleado_id and s.estado in ["pendiente", "aprobada"] and
            s.fecha_inicio <= ^fin and s.fecha_fin >= ^inicio
      )
      |> Repo.exists?()

    if solapa? do
      Ecto.Changeset.add_error(
        changeset,
        :fecha_inicio,
        "se solapa con otra solicitud pendiente o aprobada"
      )
    else
      changeset
    end
  end

  defp validar_saldo(%Ecto.Changeset{valid?: false} = changeset), do: changeset

  defp validar_saldo(changeset) do
    if Ecto.Changeset.get_field(changeset, :tipo) == "vacaciones" do
      empleado = Repo.get!(Empleado, Ecto.Changeset.get_field(changeset, :empleado_id))
      anio = Ecto.Changeset.get_field(changeset, :fecha_inicio).year
      %{dias_disponibles: disponibles} = saldo(empleado, anio)

      if Ecto.Changeset.get_field(changeset, :dias) > disponibles do
        Ecto.Changeset.add_error(
          changeset,
          :dias,
          "supera los días de vacaciones disponibles (%{disponibles})",
          disponibles: disponibles
        )
      else
        changeset
      end
    else
      changeset
    end
  end

  ## Utilidades

  defp parse_id(id) when is_integer(id) and id > 0, do: {:ok, id}

  defp parse_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {n, ""} when n > 0 -> {:ok, n}
      _ -> :error
    end
  end

  defp parse_id(_), do: :error
end
