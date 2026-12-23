defmodule VacacionometroWeb.Layouts do
  @moduledoc """
  Documento HTML base y estructura común de las pantallas.
  """
  use VacacionometroWeb, :html

  def root(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="es">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <meta name="csrf-token" content={Plug.CSRFProtection.get_csrf_token()} />
        <.live_title default="Vacacionómetro" suffix=" · Vacacionómetro">
          {assigns[:page_title]}
        </.live_title>
        <link rel="icon" href={~p"/favicon.svg"} />
        <link rel="stylesheet" href={~p"/vendor/bootstrap-modal.css"} />
        <link rel="stylesheet" href={~p"/css/app.css"} />
        <script defer src={~p"/vendor/bootstrap.bundle.min.js"}>
        </script>
        <script defer src={~p"/vendor/phoenix.min.js"}>
        </script>
        <script defer src={~p"/vendor/phoenix_live_view.min.js"}>
        </script>
        <script defer src={~p"/js/app.js"}>
        </script>
      </head>
      <body>
        {@inner_content}
      </body>
    </html>
    """
  end

  attr :flash, :map, required: true
  attr :seccion, :atom, required: true, values: [:cuadrante, :solicitudes, :empleados]
  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <a class="saltar" href="#contenido">Saltar al contenido</a>
    <header class="barra">
      <.link navigate={~p"/"} class="marca">
        <img src={~p"/favicon.svg"} alt="" width="28" height="28" /> Vacacionómetro
      </.link>
      <nav aria-label="Principal">
        <.link navigate={~p"/"} aria-current={@seccion == :cuadrante && "page"}>Cuadrante</.link>
        <.link navigate={~p"/solicitudes"} aria-current={@seccion == :solicitudes && "page"}>
          Solicitudes
        </.link>
        <.link navigate={~p"/empleados"} aria-current={@seccion == :empleados && "page"}>
          Empleados
        </.link>
      </nav>
      <.link navigate={~p"/solicitudes/nueva"} class="boton destacado">Pedir ausencia</.link>
    </header>

    <p :if={Vacacionometro.Demo.activa?()} class="demo">
      Demo con datos ficticios. Cualquiera puede verlos y cambiarlos: no escribas datos reales.
    </p>

    <main id="contenido">
      {render_slot(@inner_block)}
    </main>

    <div class="avisos" aria-live="polite">
      <div
        :for={tipo <- [:info, :error]}
        :if={mensaje = Phoenix.Flash.get(@flash, tipo)}
        class={["aviso", tipo]}
      >
        <p>{mensaje}</p>
        <button
          type="button"
          phx-click="lv:clear-flash"
          phx-value-key={tipo}
          aria-label="Cerrar aviso"
        >
          ×
        </button>
      </div>
      <p class="aviso error sin-conexion">Sin conexión con el servidor. Reintentando…</p>
    </div>
    """
  end
end
