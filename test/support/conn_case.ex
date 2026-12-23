defmodule VacacionometroWeb.ConnCase do
  @moduledoc """
  Base para los tests de controladores.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint VacacionometroWeb.Endpoint

      import Plug.Conn
      import Phoenix.ConnTest
      import VacacionometroWeb.ConnCase
      import Vacacionometro.Fixtures
    end
  end

  setup tags do
    Vacacionometro.DataCase.setup_sandbox(tags)

    conn =
      Phoenix.ConnTest.build_conn()
      |> Plug.Conn.put_req_header("accept", "application/json")

    {:ok, conn: conn}
  end
end
