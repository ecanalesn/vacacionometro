defmodule VacacionometroWeb.ChangesetJSON do
  @moduledoc """
  Errores de validación en JSON: `%{errors: %{campo: ["mensaje"]}}`.
  Los mensajes genéricos de Ecto se traducen al español.
  """

  @traducciones %{
    "can't be blank" => "es obligatorio",
    "is invalid" => "no es válido",
    "has already been taken" => "ya está registrado",
    "has invalid format" => "no tiene un formato válido",
    "must be greater than or equal to %{number}" => "debe ser mayor o igual que %{number}",
    "must be less than or equal to %{number}" => "debe ser menor o igual que %{number}",
    "should be at most %{count} character(s)" => "debe tener como máximo %{count} caracteres"
  }

  def error(%{changeset: changeset}) do
    %{errors: Ecto.Changeset.traverse_errors(changeset, &traducir/1)}
  end

  @doc "Traduce un error de changeset. También lo usan los formularios de la web."
  def traducir({mensaje, opts}) do
    mensaje = Map.get(@traducciones, mensaje, mensaje)

    Regex.replace(~r"%{(\w+)}", mensaje, fn _, clave ->
      opts |> Keyword.get(String.to_existing_atom(clave), clave) |> to_string()
    end)
  end
end
