defmodule VacacionometroWeb.FallbackController do
  @moduledoc """
  Convierte los errores que devuelven los controladores en respuestas HTTP:

    * changeset inválido → 422
    * recurso inexistente → 404
    * solicitud que ya no está pendiente → 409
    * parámetro mal formado → 400
  """
  use VacacionometroWeb, :controller

  def call(conn, {:error, %Ecto.Changeset{} = changeset}) do
    conn
    |> put_status(:unprocessable_entity)
    |> put_view(json: VacacionometroWeb.ChangesetJSON)
    |> render(:error, changeset: changeset)
  end

  def call(conn, {:error, :not_found}) do
    error(conn, :not_found, "Recurso no encontrado")
  end

  def call(conn, {:error, :no_pendiente}) do
    error(conn, :conflict, "Solo se puede aprobar o rechazar una solicitud pendiente")
  end

  def call(conn, {:error, :bad_request}) do
    error(conn, :bad_request, "Parámetros no válidos")
  end

  defp error(conn, status, detalle) do
    conn
    |> put_status(status)
    |> json(%{errors: %{detail: detalle}})
  end
end
