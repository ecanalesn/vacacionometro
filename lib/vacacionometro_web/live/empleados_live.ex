defmodule VacacionometroWeb.EmpleadosLive do
  @moduledoc """
  Plantilla con el saldo del año en curso y modal de alta.
  """
  use VacacionometroWeb, :live_view

  alias Vacacionometro.Ausencias
  alias Vacacionometro.Ausencias.Empleado

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Ausencias.subscribe()
    {:ok, cargar(socket)}
  end

  @impl true
  def handle_params(_params, _uri, %{assigns: %{live_action: :nuevo}} = socket) do
    form = %Empleado{} |> Empleado.changeset(%{}) |> to_form()
    {:noreply, assign(socket, page_title: "Añadir empleado", form: form)}
  end

  def handle_params(_params, _uri, socket) do
    {:noreply, assign(socket, page_title: "Empleados")}
  end

  @impl true
  def handle_event("validar", %{"empleado" => params}, socket) do
    changeset = Empleado.changeset(%Empleado{}, params)
    {:noreply, assign(socket, form: to_form(changeset, action: :validate))}
  end

  def handle_event("guardar", %{"empleado" => params}, socket) do
    case Ausencias.create_empleado(params) do
      {:ok, empleado} ->
        {:noreply,
         socket
         |> put_flash(:info, "#{empleado.nombre} ya está en la plantilla.")
         |> push_patch(to: ~p"/empleados")}

      {:error, changeset} ->
        {:noreply, assign(socket, form: to_form(changeset))}
    end
  end

  @impl true
  def handle_info(:ausencias_actualizadas, socket), do: {:noreply, cargar(socket)}

  defp cargar(socket) do
    empleados = Ausencias.list_empleados()
    anio = Date.utc_today().year
    assign(socket, empleados: empleados, anio: anio, saldos: Ausencias.saldos(empleados, anio))
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} seccion={:empleados}>
      <section>
        <div class="cabecera">
          <div>
            <h1>Empleados</h1>
            <p>Saldo de vacaciones de {@anio}.</p>
          </div>
          <.link patch={~p"/empleados/nuevo"} class="boton principal">Añadir empleado</.link>
        </div>

        <div :if={@empleados == []} class="vacio">
          <p>Todavía no hay empleados.</p>
        </div>

        <ul class="lista plantilla">
          <li :for={e <- @empleados} id={"empleado-#{e.id}"}>
            <div>
              <strong>{e.nombre}</strong>
              <p class="motivo">{e.email}</p>
            </div>
            <.barra_saldo saldo={@saldos[e.id]} />
            <div class="acciones">
              <.link navigate={~p"/solicitudes?#{[empleado_id: e.id]}"} class="boton">
                Ver solicitudes
              </.link>
              <.link navigate={~p"/solicitudes/nueva?#{[empleado_id: e.id]}"} class="boton">
                Pedir ausencia
              </.link>
            </div>
          </li>
        </ul>
      </section>

      <.modal
        :if={@live_action == :nuevo}
        id="modal-empleado"
        titulo="Añadir empleado"
        al_cerrar={JS.patch(~p"/empleados")}
      >
        <.form for={@form} id="form-empleado" phx-change="validar" phx-submit="guardar" novalidate>
          <div class="modal-body">
            <.campo field={@form[:nombre]} label="Nombre y apellidos" autocomplete="off" />
            <.campo
              field={@form[:email]}
              type="email"
              label="Correo electrónico"
              autocomplete="off"
              phx-debounce="blur"
            />
            <.campo
              field={@form[:dias_anuales]}
              type="number"
              label="Días de vacaciones al año"
              ayuda="Días laborables, de lunes a viernes."
              min="0"
              max="365"
            />
          </div>
          <div class="modal-footer">
            <button type="button" class="boton" data-bs-dismiss="modal">Cancelar</button>
            <button class="boton principal" phx-disable-with="Guardando…">Añadir empleado</button>
          </div>
        </.form>
      </.modal>
    </Layouts.app>
    """
  end
end
