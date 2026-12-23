defmodule VacacionometroWeb.EmpleadosLiveTest do
  use VacacionometroWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias Vacacionometro.Ausencias

  setup %{conn: conn} do
    %{conn: put_req_header(conn, "accept", "text/html")}
  end

  test "muestra el saldo del año en curso", %{conn: conn} do
    empleado = empleado_fixture(%{dias_anuales: 23})
    {:ok, vista, _html} = live(conn, "/empleados")

    assert has_element?(vista, "#empleado-#{empleado.id} .saldo", "23")
  end

  test "da de alta un empleado", %{conn: conn} do
    {:ok, vista, _html} = live(conn, "/empleados/nuevo")

    vista
    |> form("#form-empleado",
      empleado: %{nombre: "Marta Ruiz", email: "marta@ejemplo.com", dias_anuales: 25}
    )
    |> render_submit()

    assert_patch(vista, "/empleados")
    assert render(vista) =~ "Marta Ruiz ya está en la plantilla."
    assert [%{nombre: "Marta Ruiz", dias_anuales: 25}] = Ausencias.list_empleados()
  end

  test "avisa si el correo ya está registrado", %{conn: conn} do
    empleado_fixture(%{email: "ana@ejemplo.com"})
    {:ok, vista, _html} = live(conn, "/empleados/nuevo")

    vista
    |> form("#form-empleado", empleado: %{nombre: "Otra Ana", email: "ana@ejemplo.com"})
    |> render_submit()

    assert has_element?(vista, "#empleado_email-error", "Ya está registrado")
  end
end
