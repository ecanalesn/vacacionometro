defmodule VacacionometroWeb.SolicitudesLiveTest do
  use VacacionometroWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Vacacionometro.Ausencias

  setup %{conn: conn} do
    %{conn: put_req_header(conn, "accept", "text/html"), empleado: empleado_fixture()}
  end

  defp datos(empleado, cambios \\ %{}) do
    Enum.into(cambios, %{
      empleado_id: empleado.id,
      tipo: "vacaciones",
      fecha_inicio: "2027-03-01",
      fecha_fin: "2027-03-07"
    })
  end

  describe "listado" do
    test "filtra por estado y por empleado", %{conn: conn, empleado: ana} do
      luis = empleado_fixture(%{nombre: "Luis Martín"})
      de_ana = solicitud_fixture(ana)
      de_luis = solicitud_fixture(luis)
      {:ok, _} = Ausencias.aprobar_solicitud(de_luis)

      {:ok, vista, _html} = live(conn, "/solicitudes")
      assert has_element?(vista, "#solicitud-#{de_ana.id}")
      assert has_element?(vista, "#solicitud-#{de_luis.id}", "Aprobada")

      vista |> form("#filtros", estado: "pendiente") |> render_change()
      assert_patch(vista, "/solicitudes?estado=pendiente")
      assert has_element?(vista, "#solicitud-#{de_ana.id}")
      refute has_element?(vista, "#solicitud-#{de_luis.id}")

      vista |> form("#filtros", empleado_id: luis.id) |> render_change()
      assert render(vista) =~ "Ninguna solicitud coincide con estos filtros."
    end

    test "rechaza una solicitud pendiente", %{conn: conn, empleado: empleado} do
      solicitud = solicitud_fixture(empleado)
      {:ok, vista, _html} = live(conn, "/solicitudes")

      vista
      |> element("#confirmar-aceptar")
      |> render_click(%{"id" => solicitud.id, "accion" => "rechazar"})

      assert has_element?(vista, "#solicitud-#{solicitud.id}", "Rechazada")
      refute has_element?(vista, "#solicitud-#{solicitud.id} button")
    end
  end

  describe "pedir ausencia" do
    test "calcula los días antes de enviar y crea la solicitud", %{conn: conn, empleado: empleado} do
      {:ok, vista, _html} = live(conn, "/solicitudes/nueva")
      formulario = form(vista, "#form-solicitud", solicitud: datos(empleado))

      render_change(formulario)
      assert has_element?(vista, "#resumen", "5 días laborables")
      assert has_element?(vista, "#resumen", "después de esta solicitud: 17")

      render_submit(formulario)
      assert_patch(vista, "/solicitudes")
      refute has_element?(vista, "#modal-solicitud")
      assert render(vista) =~ "Solicitud enviada."
      assert [%{estado: "pendiente", dias: 5}] = Ausencias.list_solicitudes()
    end

    test "se abre en una modal sobre el listado", %{conn: conn, empleado: empleado} do
      solicitud = solicitud_fixture(empleado)
      {:ok, vista, _html} = live(conn, "/solicitudes/nueva")

      assert has_element?(vista, "#modal-solicitud.modal #form-solicitud")
      assert has_element?(vista, "#solicitud-#{solicitud.id}")
    end

    test "llega con el empleado elegido desde su ficha", %{conn: conn, empleado: empleado} do
      {:ok, vista, _html} = live(conn, "/solicitudes/nueva?empleado_id=#{empleado.id}")
      assert has_element?(vista, "option[selected][value='#{empleado.id}']")
    end

    test "avisa si no quedan días suficientes", %{conn: conn} do
      empleado = empleado_fixture(%{dias_anuales: 3})
      {:ok, vista, _html} = live(conn, "/solicitudes/nueva")

      vista |> form("#form-solicitud", solicitud: datos(empleado)) |> render_submit()

      assert has_element?(vista, "#resumen .exceso", "Supera los días disponibles de 2027: 3")
      assert Ausencias.list_solicitudes() == []
    end

    test "las bajas no gastan vacaciones", %{conn: conn, empleado: empleado} do
      {:ok, vista, _html} = live(conn, "/solicitudes/nueva")

      vista
      |> form("#form-solicitud", solicitud: datos(empleado, %{tipo: "baja_medica"}))
      |> render_change()

      assert has_element?(vista, "#resumen", "No gasta días de vacaciones.")
    end

    test "muestra el solapamiento junto a la fecha", %{conn: conn, empleado: empleado} do
      solicitud_fixture(empleado)
      {:ok, vista, _html} = live(conn, "/solicitudes/nueva")

      vista |> form("#form-solicitud", solicitud: datos(empleado)) |> render_submit()

      assert has_element?(vista, "#solicitud_fecha_inicio-error", "Se solapa con otra solicitud")
    end

    test "al enviar vacío dice qué falta", %{conn: conn} do
      {:ok, vista, _html} = live(conn, "/solicitudes/nueva")
      vista |> form("#form-solicitud") |> render_submit()

      assert has_element?(vista, "#solicitud_empleado_id-error", "Es obligatorio")
      assert has_element?(vista, "#solicitud_fecha_inicio-error", "Es obligatorio")
    end
  end
end
