defmodule VacacionometroWeb.SolicitudControllerTest do
  use VacacionometroWeb.ConnCase, async: false

  setup do
    %{empleado: empleado_fixture()}
  end

  describe "POST /api/solicitudes" do
    test "crea una solicitud pendiente y responde 201", %{conn: conn, empleado: empleado} do
      conn =
        post(conn, "/api/solicitudes",
          solicitud: %{
            empleado_id: empleado.id,
            tipo: "vacaciones",
            fecha_inicio: "2027-03-01",
            fecha_fin: "2027-03-07",
            motivo: "Puente"
          }
        )

      assert %{
               "id" => id,
               "estado" => "pendiente",
               "dias" => 5,
               "fecha_inicio" => "2027-03-01",
               "fecha_fin" => "2027-03-07"
             } = json_response(conn, 201)["data"]

      assert get_resp_header(conn, "location") == ["/api/solicitudes/#{id}"]
    end

    test "responde 422 si se solapa con otra solicitud", %{conn: conn, empleado: empleado} do
      solicitud_fixture(empleado)

      conn =
        post(conn, "/api/solicitudes",
          solicitud: %{
            empleado_id: empleado.id,
            tipo: "asuntos_propios",
            fecha_inicio: "2027-03-03",
            fecha_fin: "2027-03-03"
          }
        )

      assert json_response(conn, 422)["errors"]["fecha_inicio"] == [
               "se solapa con otra solicitud pendiente o aprobada"
             ]
    end

    test "responde 422 con fechas no válidas", %{conn: conn, empleado: empleado} do
      conn =
        post(conn, "/api/solicitudes",
          solicitud: %{
            empleado_id: empleado.id,
            tipo: "vacaciones",
            fecha_inicio: "no-es-fecha",
            fecha_fin: "2027-03-05"
          }
        )

      assert json_response(conn, 422)["errors"]["fecha_inicio"] == ["no es válido"]
    end
  end

  describe "GET /api/solicitudes" do
    test "filtra por estado", %{conn: conn, empleado: empleado} do
      pendiente = solicitud_fixture(empleado)

      {:ok, _} =
        empleado
        |> solicitud_fixture(%{fecha_inicio: ~D[2027-03-08], fecha_fin: ~D[2027-03-12]})
        |> Vacacionometro.Ausencias.aprobar_solicitud()

      conn = get(conn, "/api/solicitudes", estado: "pendiente")

      assert [%{"id" => id}] = json_response(conn, 200)["data"]
      assert id == pendiente.id
    end
  end

  describe "GET /api/solicitudes/:id" do
    test "devuelve la solicitud", %{conn: conn, empleado: empleado} do
      solicitud = solicitud_fixture(empleado)

      conn = get(conn, "/api/solicitudes/#{solicitud.id}")

      assert json_response(conn, 200)["data"]["id"] == solicitud.id
    end

    test "responde 404 si no existe", %{conn: conn} do
      assert json_response(get(conn, "/api/solicitudes/999999"), 404)
    end
  end

  describe "PATCH /api/solicitudes/:id/aprobar y /rechazar" do
    test "aprueba una solicitud pendiente", %{conn: conn, empleado: empleado} do
      solicitud = solicitud_fixture(empleado)

      conn = patch(conn, "/api/solicitudes/#{solicitud.id}/aprobar")

      assert json_response(conn, 200)["data"]["estado"] == "aprobada"
    end

    test "rechaza una solicitud pendiente", %{conn: conn, empleado: empleado} do
      solicitud = solicitud_fixture(empleado)

      conn = patch(conn, "/api/solicitudes/#{solicitud.id}/rechazar")

      assert json_response(conn, 200)["data"]["estado"] == "rechazada"
    end

    test "responde 409 si la solicitud ya no está pendiente", %{conn: conn, empleado: empleado} do
      solicitud = solicitud_fixture(empleado)
      {:ok, _} = Vacacionometro.Ausencias.aprobar_solicitud(solicitud)

      conn = patch(conn, "/api/solicitudes/#{solicitud.id}/rechazar")

      assert json_response(conn, 409)["errors"]["detail"] ==
               "Solo se puede aprobar o rechazar una solicitud pendiente"
    end

    test "responde 404 si la solicitud no existe", %{conn: conn} do
      assert json_response(patch(conn, "/api/solicitudes/999999/aprobar"), 404)
    end
  end
end
