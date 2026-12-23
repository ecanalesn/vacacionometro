defmodule Vacacionometro.Ausencias.Empleado do
  use Ecto.Schema
  import Ecto.Changeset

  alias Vacacionometro.Ausencias.Solicitud

  schema "empleados" do
    field :nombre, :string
    field :email, :string
    field :dias_anuales, :integer, default: 22

    has_many :solicitudes, Solicitud

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(empleado, attrs) do
    empleado
    |> cast(attrs, [:nombre, :email, :dias_anuales])
    |> validate_required([:nombre, :email, :dias_anuales])
    |> update_change(:email, &(&1 |> String.trim() |> String.downcase()))
    |> validate_length(:nombre, max: 120)
    |> validate_format(:email, ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/)
    |> validate_number(:dias_anuales, greater_than_or_equal_to: 0, less_than_or_equal_to: 365)
    |> unique_constraint(:email)
  end
end
