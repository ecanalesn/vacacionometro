defmodule Vacacionometro.Ausencias.CalendarioTest do
  use ExUnit.Case, async: true

  alias Vacacionometro.Ausencias.Calendario

  doctest Calendario

  # Referencia: el 1 de marzo de 2027 es lunes.

  describe "laborable?/1" do
    test "de lunes a viernes son laborables" do
      for dia <- 1..5, do: assert(Calendario.laborable?(Date.new!(2027, 3, dia)))
    end

    test "sábado y domingo no son laborables" do
      refute Calendario.laborable?(~D[2027-03-06])
      refute Calendario.laborable?(~D[2027-03-07])
    end
  end

  describe "dias_laborables/2" do
    test "una semana de lunes a viernes son 5 días" do
      assert Calendario.dias_laborables(~D[2027-03-01], ~D[2027-03-05]) == 5
    end

    test "no cuenta el fin de semana" do
      assert Calendario.dias_laborables(~D[2027-03-01], ~D[2027-03-07]) == 5
      assert Calendario.dias_laborables(~D[2027-03-01], ~D[2027-03-12]) == 10
    end

    test "un solo día laborable cuenta 1" do
      assert Calendario.dias_laborables(~D[2027-03-03], ~D[2027-03-03]) == 1
    end

    test "un fin de semana completo cuenta 0" do
      assert Calendario.dias_laborables(~D[2027-03-06], ~D[2027-03-07]) == 0
    end

    test "si la fecha de fin es anterior a la de inicio devuelve 0" do
      assert Calendario.dias_laborables(~D[2027-03-05], ~D[2027-03-01]) == 0
    end
  end
end
