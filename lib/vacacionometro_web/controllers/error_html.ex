defmodule VacacionometroWeb.ErrorHTML do
  @moduledoc """
  Página de error para el navegador (ruta inexistente, excepción no controlada…).
  """
  use VacacionometroWeb, :html

  def render(template, assigns) do
    assigns = assign(Map.put_new(assigns, :__changed__, nil), :mensaje, mensaje(template))

    ~H"""
    <!DOCTYPE html>
    <html lang="es">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <title>{@mensaje} · Vacacionómetro</title>
        <link rel="icon" href={~p"/favicon.svg"} />
        <link rel="stylesheet" href={~p"/css/app.css"} />
      </head>
      <body>
        <main class="pagina-error">
          <h1>{@mensaje}</h1>
          <p><a href="/">Volver al cuadrante</a></p>
        </main>
      </body>
    </html>
    """
  end

  defp mensaje("404" <> _), do: "Esta página no existe"
  defp mensaje("4" <> _), do: "No se ha podido atender la petición"
  defp mensaje(_), do: "Algo ha fallado en el servidor"
end
