defmodule Vacacionometro.Demo do
  @moduledoc """
  Modo demo (variable de entorno `DEMO=true`): si la base de datos está vacía,
  carga los datos de ejemplo al arrancar, y la web avisa de que son ficticios.
  """

  alias Vacacionometro.Ausencias

  def activa?, do: Application.get_env(:vacacionometro, :demo, false)

  # Va en el árbol de supervisión, entre las migraciones y el servidor web, para
  # que la primera visita ya encuentre los datos. No deja ningún proceso.
  def child_spec(_opts) do
    %{id: __MODULE__, start: {__MODULE__, :cargar, []}, restart: :temporary}
  end

  def cargar do
    if activa?() and Ausencias.list_empleados() == [] do
      :vacacionometro
      |> Application.app_dir("priv/repo/seeds.exs")
      |> Code.eval_file()
    end

    :ignore
  end
end
