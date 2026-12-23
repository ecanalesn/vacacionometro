defmodule Vacacionometro.DataCase do
  @moduledoc """
  Base para los tests que tocan la base de datos. Cada test corre dentro de
  una transacción que se deshace al terminar.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      import Vacacionometro.DataCase
      import Vacacionometro.Fixtures
    end
  end

  setup tags do
    Vacacionometro.DataCase.setup_sandbox(tags)
    :ok
  end

  def setup_sandbox(tags) do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Vacacionometro.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
  end

  @doc """
  Errores de un changeset como mapa `%{campo: ["mensaje"]}`.
  """
  def errors_on(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {mensaje, opts} ->
      Regex.replace(~r"%{(\w+)}", mensaje, fn _, clave ->
        opts |> Keyword.get(String.to_existing_atom(clave), clave) |> to_string()
      end)
    end)
  end
end
