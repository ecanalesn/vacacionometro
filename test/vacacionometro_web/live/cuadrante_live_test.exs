defmodule VacacionometroWeb.CuadranteLiveTest do
  use VacacionometroWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Vacacionometro.Ausencias

  setup %{conn: conn} do
    %{conn: put_req_header(conn, "accept", "text/html")}
  end

  test "sin empleados invita a añadir el primero", %{conn: conn} do
    {:ok, vista, _html} = live(conn, "/")
    assert has_element?(vista, "a[href='/empleados/nuevo']", "Añadir el primer empleado")
  end

  test "coloca cada ausencia en sus días y la recorta al mes visible", %{conn: conn} do
    empleado = empleado_fixture()
    solicitud_fixture(empleado, %{fecha_inicio: ~D[2027-03-29], fecha_fin: ~D[2027-04-02]})

    {:ok, vista, html} = live(conn, "/?mes=2027-03")
    assert html =~ "Marzo de 2027"
    assert has_element?(vista, ".ausencia.pendiente[style='grid-column: 30 / 33']")

    vista |> element("a[aria-label='Mes siguiente']") |> render_click()
    assert_patch(vista, "/?mes=2027-04")
    assert has_element?(vista, ".ausencia[style='grid-column: 2 / 4']")
  end

  test "no pinta las solicitudes rechazadas", %{conn: conn} do
    {:ok, _} = empleado_fixture() |> solicitud_fixture() |> Ausencias.rechazar_solicitud()

    {:ok, vista, _html} = live(conn, "/?mes=2027-03")
    refute has_element?(vista, ".ausencia")
  end

  test "un mes mal escrito muestra el actual", %{conn: conn} do
    actual = VacacionometroWeb.Fechas.mes(Date.utc_today())

    for mes <- ["hola", "2027-13", "9999-01"] do
      {:ok, _vista, html} = live(conn, "/?mes=#{mes}")
      assert html =~ actual
    end
  end

  test "aprueba una solicitud pendiente", %{conn: conn} do
    solicitud = solicitud_fixture(empleado_fixture())
    {:ok, vista, _html} = live(conn, "/?mes=2027-03")

    assert has_element?(
             vista,
             "#pendiente-#{solicitud.id} button[data-bs-target='#confirmar'][data-accion='aprobar'][data-id='#{solicitud.id}']"
           )

    # El hook copia estos datos del botón a la modal de confirmación.
    vista
    |> element("#confirmar-aceptar")
    |> render_click(%{"id" => solicitud.id, "accion" => "aprobar"})

    assert render(vista) =~ "Solicitud aprobada."
    refute has_element?(vista, "#pendiente-#{solicitud.id}")
    assert has_element?(vista, ".ausencia.aprobada")
    assert {:ok, %{estado: "aprobada"}} = Ausencias.get_solicitud(solicitud.id)
  end

  test "avisa si otra persona ya la ha revisado", %{conn: conn} do
    solicitud = solicitud_fixture(empleado_fixture())
    {:ok, vista, _html} = live(conn, "/")
    {:ok, _} = Ausencias.rechazar_solicitud(solicitud)

    html = render_click(vista, "revisar", %{"id" => solicitud.id, "accion" => "aprobar"})

    assert html =~ "Otra persona ya ha revisado esta solicitud."
    assert {:ok, %{estado: "rechazada"}} = Ausencias.get_solicitud(solicitud.id)
  end

  test "se actualiza sola cuando llega una solicitud por la API", %{conn: conn} do
    empleado = empleado_fixture()
    {:ok, vista, _html} = live(conn, "/?mes=2027-03")
    refute has_element?(vista, ".ausencia")

    build_conn()
    |> post("/api/solicitudes",
      solicitud: %{
        empleado_id: empleado.id,
        tipo: "baja_medica",
        fecha_inicio: "2027-03-01",
        fecha_fin: "2027-03-03"
      }
    )
    |> json_response(201)

    assert has_element?(vista, ".ausencia.baja_medica")
  end

  test "una ruta inexistente muestra la página de error", %{conn: conn} do
    assert conn |> get("/no-existe") |> html_response(404) =~ "Esta página no existe"
  end

  test "sirve la hoja de estilos y el JavaScript", %{conn: conn} do
    for ruta <-
          ~w(/css/app.css /js/app.js /favicon.svg /vendor/phoenix.min.js /vendor/bootstrap.bundle.min.js /vendor/bootstrap-modal.css
             /vendor/phoenix_live_view.min.js) do
      assert get(conn, ruta).status == 200, "no se sirve #{ruta}"
    end
  end
end
