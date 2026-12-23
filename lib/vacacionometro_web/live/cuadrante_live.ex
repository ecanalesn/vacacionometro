defmodule VacacionometroWeb.CuadranteLive do
  @moduledoc """
  Pantalla principal: quién falta cada día del mes, qué hay por revisar y
  cuántos días le quedan a cada empleado.
  """
  use VacacionometroWeb, :live_view

  alias Vacacionometro.Ausencias
  alias Vacacionometro.Ausencias.Calendario

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Ausencias.subscribe()
    {:ok, socket}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    mes = parse_mes(params["mes"])
    {:noreply, socket |> assign(mes: mes, page_title: Fechas.mes(mes)) |> cargar()}
  end

  @impl true
  def handle_event("revisar", params, socket), do: {:noreply, revisar(socket, params)}

  @impl true
  def handle_info(:ausencias_actualizadas, socket), do: {:noreply, cargar(socket)}

  defp cargar(%{assigns: %{mes: mes}} = socket) do
    hoy = Date.utc_today()
    empleados = Ausencias.list_empleados()
    nombres = Map.new(empleados, &{&1.id, &1.nombre})
    ausencias = Ausencias.list_ausencias_entre(mes, Date.end_of_month(mes))

    fuera_hoy =
      for s <- Ausencias.list_ausencias_entre(hoy, hoy),
          s.estado == "aprobada",
          do: nombres[s.empleado_id]

    pendientes =
      %{"estado" => "pendiente"}
      |> Ausencias.list_solicitudes()
      |> Enum.sort_by(& &1.fecha_inicio, Date)

    assign(socket,
      hoy: hoy,
      dias: Enum.to_list(Date.range(mes, Date.end_of_month(mes))),
      empleados: empleados,
      nombres: nombres,
      ausencias: Enum.group_by(ausencias, & &1.empleado_id),
      fuera_hoy: fuera_hoy,
      pendientes: pendientes,
      saldos: Ausencias.saldos(empleados, mes.year)
    )
  end

  # Un mes mal escrito en la URL lleva al mes actual.
  defp parse_mes(mes) when is_binary(mes) do
    case Date.from_iso8601(mes <> "-01") do
      {:ok, %Date{year: anio} = fecha} when anio in 1900..2999 -> fecha
      _ -> mes_actual()
    end
  end

  defp parse_mes(_), do: mes_actual()

  defp mes_actual, do: Date.beginning_of_month(Date.utc_today())

  defp ruta_mes(fecha), do: ~p"/?#{[mes: Calendar.strftime(fecha, "%Y-%m")]}"
  defp mes_anterior(mes), do: mes |> Date.add(-1) |> Date.beginning_of_month()
  defp mes_siguiente(mes), do: mes |> Date.end_of_month() |> Date.add(1)

  # La columna 1 es el nombre; el día N va en la columna N + 1. Las ausencias
  # que empiezan o acaban en otro mes se recortan al mes visible.
  defp columnas(solicitud, mes) do
    inicio = Enum.max([solicitud.fecha_inicio, mes], Date)
    fin = Enum.min([solicitud.fecha_fin, Date.end_of_month(mes)], Date)
    "grid-column: #{inicio.day + 1} / #{fin.day + 2}"
  end

  defp clases_dia(dia, hoy) do
    ["dia", not Calendario.laborable?(dia) && "festivo", dia == hoy && "hoy"]
  end

  defp frase_hoy([]), do: "Hoy está todo el equipo."
  defp frase_hoy([nombre]), do: "Hoy falta #{nombre}."

  defp frase_hoy(nombres) do
    {primeros, [ultimo]} = Enum.split(nombres, -1)
    "Hoy faltan #{Enum.join(primeros, ", ")} y #{ultimo}."
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} seccion={:cuadrante}>
      <section class="portada">
        <div class="cabecera">
          <div>
            <h1>{Fechas.mes(@mes)}</h1>
            <p>{frase_hoy(@fuera_hoy)}</p>
          </div>
          <nav class="meses" aria-label="Cambiar de mes">
            <.link patch={ruta_mes(mes_anterior(@mes))} class="boton" aria-label="Mes anterior">
              ←
            </.link>
            <.link patch={~p"/"} class="boton">Hoy</.link>
            <.link patch={ruta_mes(mes_siguiente(@mes))} class="boton" aria-label="Mes siguiente">
              →
            </.link>
          </nav>
        </div>

        <div :if={@empleados == []} class="vacio">
          <p>Todavía no hay empleados.</p>
          <.link navigate={~p"/empleados/nuevo"} class="boton principal">
            Añadir el primer empleado
          </.link>
        </div>

        <div
          :if={@empleados != []}
          id={"cuadrante-#{@mes}"}
          class="cuadrante"
          phx-hook="IrAHoy"
          tabindex="0"
          role="region"
          aria-label={"Ausencias de #{Fechas.mes(@mes)}"}
        >
          <div class="fila dias" style={"--dias: #{length(@dias)}"} aria-hidden="true">
            <span class="nombre"></span>
            <span :for={dia <- @dias} class={clases_dia(dia, @hoy)}>
              <small>{Fechas.inicial(dia)}</small>{dia.day}
            </span>
          </div>
          <ul>
            <li :for={e <- @empleados} class="fila" style={"--dias: #{length(@dias)}"}>
              <span class="nombre">{e.nombre}</span>
              <span
                :for={dia <- @dias}
                class={clases_dia(dia, @hoy)}
                style={"grid-column: #{dia.day + 1}"}
                aria-hidden="true"
              ></span>
              <.link
                :for={s <- Map.get(@ausencias, e.id, [])}
                navigate={~p"/solicitudes?#{[empleado_id: e.id]}"}
                class={["ausencia", s.tipo, s.estado]}
                style={columnas(s, @mes)}
                title={"#{nombre_tipo(s.tipo)}, #{Fechas.rango(s.fecha_inicio, s.fecha_fin)} (#{String.downcase(nombre_estado(s.estado))})"}
              >
                <span>
                  {nombre_tipo(s.tipo)}<em :if={s.estado == "pendiente"}> · pendiente</em>
                </span>
              </.link>
            </li>
          </ul>
        </div>
      </section>

      <div class="dos-columnas">
        <section id="por-revisar">
          <h2>
            {if @pendientes == [],
              do: "Nada por revisar",
              else: plural(length(@pendientes), "solicitud por revisar", "solicitudes por revisar")}
          </h2>
          <p :if={@pendientes == []}>Las solicitudes nuevas aparecerán aquí.</p>
          <ul class="lista">
            <li :for={s <- @pendientes} id={"pendiente-#{s.id}"}>
              <div>
                <strong>{@nombres[s.empleado_id]}</strong>
                <p>
                  <span class={["tipo", s.tipo]}>{nombre_tipo(s.tipo)}</span>
                  {Fechas.rango(s.fecha_inicio, s.fecha_fin)} · {plural(s.dias, "día", "días")}
                </p>
                <p :if={s.motivo} class="motivo">{s.motivo}</p>
              </div>
              <.acciones solicitud={s} nombre={@nombres[s.empleado_id]} />
            </li>
          </ul>
        </section>

        <section :if={@empleados != []} id="saldos">
          <h2>Vacaciones de {@mes.year}</h2>
          <ul class="lista">
            <li :for={e <- @empleados}>
              <strong>{e.nombre}</strong>
              <.barra_saldo saldo={@saldos[e.id]} />
            </li>
          </ul>
        </section>
      </div>

      <.modal_confirmar />
    </Layouts.app>
    """
  end
end
