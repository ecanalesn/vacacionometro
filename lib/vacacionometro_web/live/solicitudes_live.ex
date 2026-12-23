defmodule VacacionometroWeb.SolicitudesLive do
  @moduledoc """
  Listado de solicitudes con filtros y modal para pedir una ausencia.
  """
  use VacacionometroWeb, :live_view

  alias Vacacionometro.Ausencias
  alias Vacacionometro.Ausencias.Solicitud

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Ausencias.subscribe()
    {:ok, assign(socket, filtros: %{})}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {:noreply, socket |> cargar_empleados() |> aplicar(socket.assigns.live_action, params)}
  end

  defp aplicar(socket, :index, params) do
    socket
    |> assign(page_title: "Solicitudes", filtros: limpiar_filtros(params))
    |> cargar_solicitudes()
  end

  defp aplicar(socket, :nueva, params) do
    inicial = %{"tipo" => "vacaciones", "empleado_id" => params["empleado_id"]}

    socket
    |> assign(page_title: "Pedir ausencia")
    |> cargar_solicitudes()
    |> asignar_form(Solicitud.changeset(%Solicitud{}, inicial))
  end

  @impl true
  def handle_event("filtrar", params, socket) do
    {:noreply, push_patch(socket, to: ~p"/solicitudes?#{limpiar_filtros(params)}")}
  end

  def handle_event("validar", %{"solicitud" => params}, socket) do
    changeset = %Solicitud{} |> Solicitud.changeset(params) |> Map.put(:action, :validate)
    {:noreply, asignar_form(socket, changeset)}
  end

  def handle_event("guardar", %{"solicitud" => params}, socket) do
    case Ausencias.create_solicitud(params) do
      {:ok, _solicitud} ->
        {:noreply,
         socket
         |> put_flash(:info, "Solicitud enviada. Queda pendiente de revisión.")
         |> push_patch(to: ~p"/solicitudes?#{socket.assigns.filtros}")}

      {:error, changeset} ->
        {:noreply, asignar_form(socket, %{changeset | action: :insert})}
    end
  end

  def handle_event("revisar", params, socket), do: {:noreply, revisar(socket, params)}

  @impl true
  def handle_info(:ausencias_actualizadas, socket) do
    socket = socket |> cargar_empleados() |> cargar_solicitudes()

    case socket.assigns.live_action do
      :index -> {:noreply, socket}
      # El saldo que ve quien está rellenando el formulario puede haber cambiado.
      :nueva -> {:noreply, asignar_form(socket, socket.assigns.form.source)}
    end
  end

  defp cargar_empleados(socket) do
    empleados = Ausencias.list_empleados()
    assign(socket, empleados: empleados, nombres: Map.new(empleados, &{&1.id, &1.nombre}))
  end

  defp cargar_solicitudes(socket) do
    assign(socket, solicitudes: Ausencias.list_solicitudes(socket.assigns.filtros))
  end

  defp limpiar_filtros(params) do
    for {clave, valor} <- Map.take(params, ~w(estado empleado_id)),
        is_binary(valor) and valor != "",
        clave != "estado" or valor in Solicitud.estados(),
        into: %{},
        do: {clave, valor}
  end

  defp asignar_form(socket, changeset) do
    assign(socket, form: to_form(changeset), resumen: resumen(changeset))
  end

  # Lo que cuesta la solicitud antes de enviarla. La comprobación que vale es
  # la del contexto al guardar.
  defp resumen(changeset) do
    dias = Ecto.Changeset.get_field(changeset, :dias)
    empleado_id = Ecto.Changeset.get_field(changeset, :empleado_id)

    with true <- is_integer(dias),
         {:ok, empleado} <- Ausencias.get_empleado(empleado_id) do
      anio = Ecto.Changeset.get_field(changeset, :fecha_inicio).year
      gasta? = Ecto.Changeset.get_field(changeset, :tipo) == "vacaciones"
      disponibles = Ausencias.saldo(empleado, anio).dias_disponibles

      %{dias: dias, anio: anio, gasta?: gasta?, disponibles: disponibles}
    else
      _ -> nil
    end
  end

  defp texto_saldo(%{gasta?: false}), do: "No gasta días de vacaciones."

  defp texto_saldo(%{dias: dias, disponibles: disponibles, anio: anio}) when dias > disponibles do
    "Supera los días disponibles de #{anio}: #{disponibles}."
  end

  defp texto_saldo(%{dias: dias, disponibles: disponibles, anio: anio}) do
    "Días disponibles de #{anio} después de esta solicitud: #{disponibles - dias}."
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} seccion={:solicitudes}>
      <section>
        <div class="cabecera">
          <h1>Solicitudes</h1>
          <form id="filtros" class="filtros" phx-change="filtrar" phx-submit="filtrar">
            <label>
              Estado
              <select id="filtro-estado" name="estado">
                {Phoenix.HTML.Form.options_for_select(
                  [{"Todos", ""} | Enum.map(Solicitud.estados(), &{nombre_estado(&1), &1})],
                  @filtros["estado"]
                )}
              </select>
            </label>
            <label>
              Empleado
              <select id="filtro-empleado" name="empleado_id">
                {Phoenix.HTML.Form.options_for_select(
                  [{"Todos", ""} | Enum.map(@empleados, &{&1.nombre, &1.id})],
                  @filtros["empleado_id"]
                )}
              </select>
            </label>
          </form>
        </div>

        <div :if={@solicitudes == []} class="vacio">
          <p :if={@filtros == %{}}>Todavía no hay solicitudes.</p>
          <p :if={@filtros != %{}}>Ninguna solicitud coincide con estos filtros.</p>
          <.link :if={@filtros != %{}} patch={~p"/solicitudes"} class="boton">Quitar filtros</.link>
        </div>

        <table :if={@solicitudes != []} class="tabla">
          <thead>
            <tr>
              <th scope="col">Empleado</th>
              <th scope="col">Tipo</th>
              <th scope="col">Fechas</th>
              <th scope="col" class="numero">Días</th>
              <th scope="col">Motivo</th>
              <th scope="col">Estado</th>
            </tr>
          </thead>
          <tbody>
            <tr :for={s <- @solicitudes} id={"solicitud-#{s.id}"}>
              <th scope="row">{@nombres[s.empleado_id]}</th>
              <td><span class={["tipo", s.tipo]}>{nombre_tipo(s.tipo)}</span></td>
              <td class="fechas">{Fechas.rango(s.fecha_inicio, s.fecha_fin)}</td>
              <td class="numero" data-etiqueta="días">{s.dias}</td>
              <td class="motivo">{s.motivo}</td>
              <td>
                <.acciones
                  :if={s.estado == "pendiente"}
                  solicitud={s}
                  nombre={@nombres[s.empleado_id]}
                />
                <span :if={s.estado != "pendiente"} class={["estado", s.estado]}>
                  {nombre_estado(s.estado)}
                </span>
              </td>
            </tr>
          </tbody>
        </table>
      </section>

      <.modal_confirmar />

      <.modal
        :if={@live_action == :nueva}
        id="modal-solicitud"
        titulo="Pedir ausencia"
        al_cerrar={JS.patch(~p"/solicitudes?#{@filtros}")}
      >
        <div :if={@empleados == []} class="modal-body vacio">
          <p>Antes de pedir una ausencia tiene que haber algún empleado.</p>
          <.link navigate={~p"/empleados/nuevo"} class="boton principal">Añadir empleado</.link>
        </div>

        <.form
          :if={@empleados != []}
          for={@form}
          id="form-solicitud"
          phx-change="validar"
          phx-submit="guardar"
          novalidate
        >
          <div class="modal-body">
            <.campo
              field={@form[:empleado_id]}
              type="select"
              label="Empleado"
              prompt="Elige un empleado"
              options={Enum.map(@empleados, &{&1.nombre, &1.id})}
            />

            <fieldset>
              <legend>Tipo</legend>
              <div class="opciones">
                <label :for={tipo <- Solicitud.tipos()} class={tipo}>
                  <input
                    type="radio"
                    id={"solicitud_tipo_#{tipo}"}
                    name={@form[:tipo].name}
                    value={tipo}
                    checked={@form[:tipo].value == tipo}
                  />
                  {nombre_tipo(tipo)}
                </label>
              </div>
            </fieldset>

            <div class="pareja">
              <.campo field={@form[:fecha_inicio]} type="date" label="Primer día" />
              <.campo field={@form[:fecha_fin]} type="date" label="Último día" />
            </div>

            <.campo field={@form[:motivo]} label="Motivo (opcional)" maxlength="500" />

            <div id="resumen" class="resumen" aria-live="polite">
              <p :if={!@resumen}>
                Elige empleado y fechas para ver cuántos días laborables son.
              </p>
              <p
                :if={@resumen}
                class={@resumen.gasta? && @resumen.dias > @resumen.disponibles && "exceso"}
              >
                <strong>{plural(@resumen.dias, "día laborable", "días laborables")}</strong>
                {texto_saldo(@resumen)}
              </p>
            </div>
          </div>
          <div class="modal-footer">
            <button type="button" class="boton" data-bs-dismiss="modal">Cancelar</button>
            <button class="boton principal" phx-disable-with="Enviando…">Enviar solicitud</button>
          </div>
        </.form>
      </.modal>
    </Layouts.app>
    """
  end
end
