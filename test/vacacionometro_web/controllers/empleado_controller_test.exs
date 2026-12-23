defmodule VacacionometroWeb.EmpleadoControllerTest do
  use VacacionometroWeb.ConnCase, async: false

  describe "GET /api/empleados" do
    test "lista los empleados", %{conn: conn} do
      empleado = empleado_fixture(%{nombre: "Ana García"})

      conn = get(conn, "/api/empleados")

      assert [%{"id" => id, "nombre" => "Ana García"}] = json_response(conn, 200)["data"]
      assert id == empleado.id
    end
  end

  describe "POST /api/empleados" do
    test "crea un empleado y responde 201", %{conn: conn} do
      conn =
        post(conn, "/api/empleados",
          empleado: %{nombre: "Luis Martín", email: "luis@ejemplo.com", dias_anuales: 23}
        )

      assert %{"id" => id, "dias_anuales" => 23} = json_response(conn, 201)["data"]
      assert get_resp_header(conn, "location") == ["/api/empleados/#{id}"]
    end

    test "con datos no válidos responde 422 con los errores en español", %{conn: conn} do
      conn = post(conn, "/api/empleados", empleado: %{email: "no-es-un-email"})

      assert json_response(conn, 422)["errors"] == %{
               "nombre" => ["es obligatorio"],
               "email" => ["no tiene un formato válido"]
             }
    end
  end

  describe "GET /api/empleados/:id" do
    test "devuelve el empleado", %{conn: conn} do
      empleado = empleado_fixture()

      conn = get(conn, "/api/empleados/#{empleado.id}")

      assert json_response(conn, 200)["data"]["email"] == empleado.email
    end

    test "responde 404 si no existe", %{conn: conn} do
      assert json_response(get(conn, "/api/empleados/999999"), 404)
      assert json_response(get(conn, "/api/empleados/abc"), 404)
    end
  end

  describe "GET /api/empleados/:id/saldo" do
    test "devuelve el saldo del año pedido", %{conn: conn} do
      empleado = empleado_fixture()
      solicitud_fixture(empleado)

      conn = get(conn, "/api/empleados/#{empleado.id}/saldo", anio: "2027")

      assert json_response(conn, 200)["data"] == %{
               "empleado_id" => empleado.id,
               "anio" => 2027,
               "dias_anuales" => 22,
               "dias_disfrutados" => 0,
               "dias_pendientes" => 5,
               "dias_disponibles" => 17
             }
    end

    test "responde 400 si el año no es válido", %{conn: conn} do
      empleado = empleado_fixture()

      conn = get(conn, "/api/empleados/#{empleado.id}/saldo", anio: "dos mil")

      assert json_response(conn, 400)
    end
  end
end
