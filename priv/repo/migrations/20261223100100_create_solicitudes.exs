defmodule Vacacionometro.Repo.Migrations.CreateSolicitudes do
  use Ecto.Migration

  def change do
    create table(:solicitudes) do
      add :empleado_id, references(:empleados, on_delete: :delete_all), null: false
      add :tipo, :string, null: false
      add :fecha_inicio, :date, null: false
      add :fecha_fin, :date, null: false
      add :dias, :integer, null: false
      add :estado, :string, null: false, default: "pendiente"
      add :motivo, :string

      timestamps(type: :utc_datetime)
    end

    create index(:solicitudes, [:empleado_id, :fecha_inicio])
    create index(:solicitudes, [:estado])
  end
end
