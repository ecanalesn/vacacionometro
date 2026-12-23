defmodule VacacionometroWeb do
  @moduledoc """
  Punto de entrada de la capa web: `use VacacionometroWeb, :controller`,
  `:router`, `:live_view` o `:html`.
  """

  def static_paths, do: ~w(css js vendor favicon.svg)

  def router do
    quote do
      use Phoenix.Router, helpers: false

      import Plug.Conn
      import Phoenix.Controller
      import Phoenix.LiveView.Router
    end
  end

  def controller do
    quote do
      use Phoenix.Controller, formats: [:json]

      import Plug.Conn
    end
  end

  def live_view do
    quote do
      use Phoenix.LiveView

      unquote(html_helpers())
    end
  end

  def html do
    quote do
      use Phoenix.Component

      unquote(html_helpers())
    end
  end

  defp html_helpers do
    quote do
      import VacacionometroWeb.Componentes

      alias Phoenix.LiveView.JS
      alias VacacionometroWeb.{Fechas, Layouts}

      use Phoenix.VerifiedRoutes,
        endpoint: VacacionometroWeb.Endpoint,
        router: VacacionometroWeb.Router,
        statics: VacacionometroWeb.static_paths()
    end
  end

  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
