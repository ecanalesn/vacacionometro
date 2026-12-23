defmodule VacacionometroWeb.ErrorJSON do
  @moduledoc """
  Respuesta para los errores que no pasan por un controlador
  (ruta inexistente, excepción no controlada…).
  """

  def render(template, _assigns) do
    %{errors: %{detail: Phoenix.Controller.status_message_from_template(template)}}
  end
end
