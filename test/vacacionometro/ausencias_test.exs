defmodule Vacacionometro.AusenciasTest do
  use Vacacionometro.DataCase, async: false

  alias Vacacionometro.Ausencias
  alias Vacacionometro.Ausencias.Solicitud

  describe "empleados" do
    test "create_empleado/1 con datos válidos crea el empleado" do
      assert {:ok, empleado} =
               Ausencias.create_empleado(%{nombre: "Luis", email: " Luis@Ejemplo.com "})

      assert empleado.email == "luis@ejemplo.com"
      assert empleado.dias_anuales == 22
    end

    test "create_empleado/1 exige nombre y un email válido" do
      assert {:error, changeset} = Ausencias.create_empleado(%{email: "no-es-un-email"})
      errores = errors_on(changeset)
      assert errores.nombre == ["can't be blank"]
      assert errores.email == ["has invalid format"]
    end

    test "create_empleado/1 no permite emails repetidos" do
      empleado_fixture(%{email: "repetido@ejemplo.com"})

      assert {:error, changeset} =
               Ausencias.create_empleado(%{nombre: "Otra", email: "repetido@ejemplo.com"})

      assert "has already been taken" in errors_on(changeset).email
    end

    test "get_empleado/1 devuelve :not_found si no existe o el id no es válido" do
      assert {:error, :not_found} = Ausencias.get_empleado("999999")
      assert {:error, :not_found} = Ausencias.get_empleado("abc")
    end
  end

  describe "create_solicitud/1" do
    setup do
      %{empleado: empleado_fixture()}
    end

    test "crea la solicitud pendiente y calcula los días laborables", %{empleado: empleado} do
      assert {:ok, %Solicitud{} = solicitud} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "vacaciones",
                 fecha_inicio: ~D[2027-03-01],
                 fecha_fin: ~D[2027-03-07]
               })

      assert solicitud.estado == "pendiente"
      assert solicitud.dias == 5
    end

    test "ignora un estado enviado desde fuera", %{empleado: empleado} do
      solicitud = solicitud_fixture(empleado, %{estado: "aprobada"})
      assert solicitud.estado == "pendiente"
    end

    test "la fecha de fin no puede ser anterior a la de inicio", %{empleado: empleado} do
      assert {:error, changeset} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "vacaciones",
                 fecha_inicio: ~D[2027-03-05],
                 fecha_fin: ~D[2027-03-01]
               })

      assert errors_on(changeset).fecha_fin == ["no puede ser anterior a la fecha de inicio"]
    end

    test "no puede abarcar dos años", %{empleado: empleado} do
      assert {:error, changeset} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "vacaciones",
                 fecha_inicio: ~D[2027-12-27],
                 fecha_fin: ~D[2028-01-04]
               })

      assert errors_on(changeset).fecha_fin == ["debe ser del mismo año que la fecha de inicio"]
    end

    test "un periodo sin días laborables no es válido", %{empleado: empleado} do
      assert {:error, changeset} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "asuntos_propios",
                 fecha_inicio: ~D[2027-03-06],
                 fecha_fin: ~D[2027-03-07]
               })

      assert errors_on(changeset).fecha_inicio == ["el periodo no incluye ningún día laborable"]
    end

    test "el tipo tiene que ser uno de los admitidos", %{empleado: empleado} do
      assert {:error, changeset} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "excedencia",
                 fecha_inicio: ~D[2027-03-01],
                 fecha_fin: ~D[2027-03-05]
               })

      assert errors_on(changeset).tipo == ["is invalid"]
    end

    test "el empleado tiene que existir" do
      assert {:error, changeset} =
               Ausencias.create_solicitud(%{
                 empleado_id: 999_999,
                 tipo: "vacaciones",
                 fecha_inicio: ~D[2027-03-01],
                 fecha_fin: ~D[2027-03-05]
               })

      assert errors_on(changeset).empleado_id == ["no existe"]
    end

    test "no se puede solapar con otra solicitud pendiente o aprobada", %{empleado: empleado} do
      solicitud_fixture(empleado)

      assert {:error, changeset} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "asuntos_propios",
                 fecha_inicio: ~D[2027-03-05],
                 fecha_fin: ~D[2027-03-08]
               })

      assert errors_on(changeset).fecha_inicio == [
               "se solapa con otra solicitud pendiente o aprobada"
             ]
    end

    test "una solicitud rechazada no bloquea esas fechas", %{empleado: empleado} do
      {:ok, _} = empleado |> solicitud_fixture() |> Ausencias.rechazar_solicitud()

      assert {:ok, _} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "vacaciones",
                 fecha_inicio: ~D[2027-03-01],
                 fecha_fin: ~D[2027-03-05]
               })
    end

    test "las solicitudes de otro empleado no cuentan como solapamiento", %{empleado: empleado} do
      solicitud_fixture(empleado)
      otro = empleado_fixture()

      assert {:ok, _} =
               Ausencias.create_solicitud(%{
                 empleado_id: otro.id,
                 tipo: "vacaciones",
                 fecha_inicio: ~D[2027-03-01],
                 fecha_fin: ~D[2027-03-05]
               })
    end

    test "las vacaciones no pueden superar el saldo disponible", %{empleado: empleado} do
      # Del 21 de junio al 23 de julio de 2027: 25 días laborables (> 22).
      assert {:error, changeset} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "vacaciones",
                 fecha_inicio: ~D[2027-06-21],
                 fecha_fin: ~D[2027-07-23]
               })

      assert errors_on(changeset).dias == ["supera los días de vacaciones disponibles (22)"]
    end

    test "las solicitudes pendientes también reservan saldo", %{empleado: empleado} do
      # 20 días pendientes; quedan 2 y se piden 5.
      solicitud_fixture(empleado, %{fecha_inicio: ~D[2027-06-21], fecha_fin: ~D[2027-07-16]})

      assert {:error, changeset} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "vacaciones",
                 fecha_inicio: ~D[2027-05-31],
                 fecha_fin: ~D[2027-06-04]
               })

      assert errors_on(changeset).dias == ["supera los días de vacaciones disponibles (2)"]
    end

    test "rechazar una solicitud libera su saldo", %{empleado: empleado} do
      grande =
        solicitud_fixture(empleado, %{fecha_inicio: ~D[2027-06-21], fecha_fin: ~D[2027-07-16]})

      {:ok, _} = Ausencias.rechazar_solicitud(grande)

      assert {:ok, _} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "vacaciones",
                 fecha_inicio: ~D[2027-05-31],
                 fecha_fin: ~D[2027-06-04]
               })
    end

    test "una baja médica no consume días de vacaciones", %{empleado: empleado} do
      assert {:ok, _} =
               Ausencias.create_solicitud(%{
                 empleado_id: empleado.id,
                 tipo: "baja_medica",
                 fecha_inicio: ~D[2027-06-21],
                 fecha_fin: ~D[2027-07-23]
               })

      assert Ausencias.saldo(empleado, 2027).dias_disponibles == 22
    end
  end

  describe "saldo/2" do
    test "separa días disfrutados, pendientes y disponibles" do
      empleado = empleado_fixture()
      {:ok, _} = empleado |> solicitud_fixture() |> Ausencias.aprobar_solicitud()
      solicitud_fixture(empleado, %{fecha_inicio: ~D[2027-03-08], fecha_fin: ~D[2027-03-12]})

      assert Ausencias.saldo(empleado, 2027) == %{
               empleado_id: empleado.id,
               anio: 2027,
               dias_anuales: 22,
               dias_disfrutados: 5,
               dias_pendientes: 5,
               dias_disponibles: 12
             }
    end

    test "solo cuenta las vacaciones del año pedido" do
      empleado = empleado_fixture()
      solicitud_fixture(empleado)

      assert Ausencias.saldo(empleado, 2028).dias_disponibles == 22
    end
  end

  describe "aprobar y rechazar" do
    setup do
      %{solicitud: solicitud_fixture(empleado_fixture())}
    end

    test "aprobar_solicitud/1 aprueba una solicitud pendiente", %{solicitud: solicitud} do
      assert {:ok, %Solicitud{estado: "aprobada"}} = Ausencias.aprobar_solicitud(solicitud)
    end

    test "rechazar_solicitud/1 rechaza una solicitud pendiente", %{solicitud: solicitud} do
      assert {:ok, %Solicitud{estado: "rechazada"}} = Ausencias.rechazar_solicitud(solicitud)
    end

    test "una solicitud ya revisada no se puede volver a cambiar", %{solicitud: solicitud} do
      {:ok, _} = Ausencias.aprobar_solicitud(solicitud)

      assert {:error, :no_pendiente} = Ausencias.aprobar_solicitud(solicitud)
      assert {:error, :no_pendiente} = Ausencias.rechazar_solicitud(solicitud)
    end
  end

  describe "list_solicitudes/1" do
    test "filtra por estado y por empleado" do
      ana = empleado_fixture()
      luis = empleado_fixture()
      de_ana = solicitud_fixture(ana)
      de_luis = solicitud_fixture(luis)
      {:ok, _} = Ausencias.aprobar_solicitud(de_luis)

      assert [%{id: id}] = Ausencias.list_solicitudes(%{"estado" => "pendiente"})
      assert id == de_ana.id

      assert [%{id: id}] = Ausencias.list_solicitudes(%{"empleado_id" => to_string(luis.id)})
      assert id == de_luis.id

      assert Ausencias.list_solicitudes(%{"empleado_id" => "abc"}) == []
      assert length(Ausencias.list_solicitudes()) == 2
    end
  end
end
