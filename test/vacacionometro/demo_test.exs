defmodule Vacacionometro.DemoTest do
  use VacacionometroWeb.ConnCase, async: false

  import ExUnit.CaptureIO

  alias Vacacionometro.{Ausencias, Demo}

  defp activar_demo do
    Application.put_env(:vacacionometro, :demo, true)
    on_exit(fn -> Application.delete_env(:vacacionometro, :demo) end)
  end

  defp portada(conn) do
    conn |> put_req_header("accept", "text/html") |> get("/") |> html_response(200)
  end

  test "sin modo demo no carga nada ni muestra el aviso", %{conn: conn} do
    assert Demo.cargar() == :ignore
    assert Ausencias.list_empleados() == []
    refute portada(conn) =~ "Demo con datos ficticios"
  end

  test "en modo demo carga los datos de ejemplo una sola vez y avisa", %{conn: conn} do
    activar_demo()

    capture_io(fn ->
      assert Demo.cargar() == :ignore
      assert Demo.cargar() == :ignore
    end)

    assert length(Ausencias.list_empleados()) == 3
    assert portada(conn) =~ "Demo con datos ficticios"
  end

  test "en modo demo respeta los datos que ya haya" do
    activar_demo()
    empleado = empleado_fixture()

    Demo.cargar()

    assert [%{id: id}] = Ausencias.list_empleados()
    assert id == empleado.id
  end
end
