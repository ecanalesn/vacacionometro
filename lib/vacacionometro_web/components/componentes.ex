defmodule VacacionometroWeb.Componentes do
  @moduledoc """
  Componentes compartidos por las pantallas.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.JS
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

  @doc """
  Modal de Bootstrap que se abre al aparecer en la página. Al cerrarla se
  ejecuta `al_cerrar`, que debe llevar a una ruta en la que ya no se muestre.
  """
  attr :id, :string, required: true
  attr :titulo, :string, required: true
  attr :al_cerrar, JS, required: true
  slot :inner_block, required: true

  def modal(assigns) do
    ~H"""
    <div
      id={@id}
      class="modal fade"
      tabindex="-1"
      aria-labelledby={"#{@id}-titulo"}
      phx-hook="ModalAbierta"
      phx-mounted={JS.ignore_attributes(~w(class style aria-hidden aria-modal role))}
      data-al-cerrar={@al_cerrar}
    >
      <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
          <div class="modal-header">
            <h2 class="modal-title" id={"#{@id}-titulo"}>{@titulo}</h2>
            <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Cerrar"></button>
          </div>
          {render_slot(@inner_block)}
        </div>
      </div>
    </div>
    """
  end

  @doc """
  Modal única para confirmar una revisión. Los botones de `acciones/1` la abren
  y el hook la rellena con sus datos; por eso LiveView no toca su contenido.
  """
  def modal_confirmar(assigns) do
    ~H"""
    <div
      id="confirmar"
      class="modal fade"
      tabindex="-1"
      aria-labelledby="confirmar-titulo"
      aria-describedby="confirmar-texto"
      aria-hidden="true"
      phx-hook="ModalConfirmar"
      phx-update="ignore"
    >
      <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
          <div class="modal-header">
            <h2 class="modal-title" id="confirmar-titulo"></h2>
            <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Cerrar"></button>
          </div>
          <div class="modal-body" id="confirmar-texto">
            <p><strong id="confirmar-resumen"></strong></p>
            <p>Esta decisión no se puede deshacer.</p>
          </div>
          <div class="modal-footer">
            <button type="button" class="boton" data-bs-dismiss="modal">Cancelar</button>
            <button
              type="button"
              id="confirmar-aceptar"
              class="boton"
              data-bs-dismiss="modal"
              phx-click="revisar"
            ></button>
          </div>
        </div>
      </div>
    </div>
    """
  end

  @doc "Botones para aprobar o rechazar una solicitud pendiente. Abren `modal_confirmar/1`."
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
        :for={{accion, texto} <- [{"aprobar", "Aprobar"}, {"rechazar", "Rechazar"}]}
        type="button"
        class={["boton", accion]}
        data-bs-toggle="modal"
        data-bs-target="#confirmar"
        data-id={@solicitud.id}
        data-accion={accion}
        data-resumen={@resumen}
        aria-label={"#{texto}: #{@resumen}"}
      >
        {texto}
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
