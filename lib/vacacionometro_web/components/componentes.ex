defmodule VacacionometroWeb.Componentes do
  @moduledoc """
  Componentes compartidos por las pantallas.
  """
  use Phoenix.Component

  alias Vacacionometro.Ausencias
  alias VacacionometroWeb.{ChangesetJSON, Fechas}

  @tipos %{
    "vacaciones" => "Vacaciones",
    "asuntos_propios" => "Asuntos propios",
    "baja_medica" => "Baja médica"
  }
  @estados %{"pendiente" => "Pendiente", "aprobada" => "Aprobada", "rechazada" => "Rechazada"}

  def nombre_tipo(tipo), do: Map.fetch!(@tipos, tipo)
  def nombre_estado(estado), do: Map.fetch!(@estados, estado)

  def plural(1, singular, _plural), do: "1 #{singular}"
  def plural(n, _singular, plural), do: "#{n} #{plural}"

  @doc "Campo de formulario con etiqueta, ayuda y errores asociados."
  attr :field, Phoenix.HTML.FormField, required: true
  attr :label, :string, required: true
  attr :type, :string, default: "text"
  attr :options, :list, default: []
  attr :prompt, :string, default: nil
  attr :ayuda, :string, default: nil
  attr :rest, :global, include: ~w(min max maxlength placeholder autocomplete required)

  def campo(assigns) do
    %{field: field, ayuda: ayuda} = assigns

    errores =
      if used_input?(field), do: Enum.map(field.errors, &ChangesetJSON.traducir/1), else: []

    descrito =
      [ayuda && "#{field.id}-ayuda", errores != [] && "#{field.id}-error"]
      |> Enum.filter(& &1)
      |> Enum.join(" ")

    assigns =
      assign(assigns, errores: errores, descrito: if(descrito != "", do: descrito))

    ~H"""
    <div class="campo">
      <label for={@field.id}>{@label}</label>
      <select
        :if={@type == "select"}
        id={@field.id}
        name={@field.name}
        aria-invalid={@errores != [] && "true"}
        aria-describedby={@descrito}
        {@rest}
      >
        <option :if={@prompt} value="">{@prompt}</option>
        {Phoenix.HTML.Form.options_for_select(@options, @field.value)}
      </select>
      <input
        :if={@type != "select"}
        id={@field.id}
        name={@field.name}
        type={@type}
        value={Phoenix.HTML.Form.normalize_value(@type, @field.value)}
        aria-invalid={@errores != [] && "true"}
        aria-describedby={@descrito}
        {@rest}
      />
      <p :if={@ayuda} id={"#{@field.id}-ayuda"} class="ayuda">{@ayuda}</p>
      <p :if={@errores != []} id={"#{@field.id}-error"} class="error-campo">
        {@errores |> Enum.join(", ") |> mayuscula()}
      </p>
    </div>
    """
  end

  defp mayuscula(<<primera::utf8, resto::binary>>), do: String.upcase(<<primera::utf8>>) <> resto

  @doc "Barra con los días disfrutados, pendientes y disponibles de un año."
  attr :saldo, :map, required: true

  def barra_saldo(assigns) do
    ~H"""
    <div class="saldo">
      <p>
        <strong>{@saldo.dias_disponibles}</strong>
        de {plural(@saldo.dias_anuales, "día disponible", "días disponibles")}
      </p>
      <div class="medidor" aria-hidden="true">
        <span class="disfrutado" style={"flex-grow: #{@saldo.dias_disfrutados}"}></span>
        <span class="reservado" style={"flex-grow: #{@saldo.dias_pendientes}"}></span>
        <span class="libre" style={"flex-grow: #{max(@saldo.dias_disponibles, 0)}"}></span>
      </div>
      <p class="detalle">
        {plural(@saldo.dias_disfrutados, "aprobado", "aprobados")} · {plural(
          @saldo.dias_pendientes,
          "pendiente",
          "pendientes"
        )}
      </p>
    </div>
    """
  end

  @doc "Botones para aprobar o rechazar una solicitud pendiente."
  attr :solicitud, :map, required: true
  attr :nombre, :string, required: true

  def acciones(assigns) do
    assigns =
      assign(
        assigns,
        :resumen,
        "#{assigns.nombre}, #{Fechas.rango(assigns.solicitud.fecha_inicio, assigns.solicitud.fecha_fin)}"
      )

    ~H"""
    <div class="acciones">
      <button
        type="button"
        class="boton aprobar"
        phx-click="revisar"
        phx-value-id={@solicitud.id}
        phx-value-accion="aprobar"
        phx-disable-with="Aprobando…"
        data-confirm={"¿Aprobar la solicitud de #{@resumen}? No se puede deshacer."}
        aria-label={"Aprobar: #{@resumen}"}
      >
        Aprobar
      </button>
      <button
        type="button"
        class="boton rechazar"
        phx-click="revisar"
        phx-value-id={@solicitud.id}
        phx-value-accion="rechazar"
        phx-disable-with="Rechazando…"
        data-confirm={"¿Rechazar la solicitud de #{@resumen}? No se puede deshacer."}
        aria-label={"Rechazar: #{@resumen}"}
      >
        Rechazar
      </button>
    </div>
    """
  end

  @doc """
  Aprueba o rechaza una solicitud y deja el resultado en el flash. La pantalla
  se refresca al recibir el aviso del contexto, como con cualquier otro cambio.
  """
  def revisar(socket, %{"id" => id, "accion" => accion}) when accion in ~w(aprobar rechazar) do
    {cambiar, hecho} =
      case accion do
        "aprobar" -> {&Ausencias.aprobar_solicitud/1, "Solicitud aprobada."}
        "rechazar" -> {&Ausencias.rechazar_solicitud/1, "Solicitud rechazada."}
      end

    socket = Phoenix.LiveView.clear_flash(socket)

    with {:ok, solicitud} <- Ausencias.get_solicitud(id),
         {:ok, _} <- cambiar.(solicitud) do
      Phoenix.LiveView.put_flash(socket, :info, hecho)
    else
      {:error, :no_pendiente} ->
        Phoenix.LiveView.put_flash(socket, :error, "Otra persona ya ha revisado esta solicitud.")

      {:error, :not_found} ->
        Phoenix.LiveView.put_flash(socket, :error, "Esta solicitud ya no existe.")
    end
  end
end
