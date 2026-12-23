defmodule Vacacionometro.Repo.Migrations.CreateEmpleados do
  use Ecto.Migration

  def change do
    create table(:empleados) do
      add :nombre, :string, null: false
      add :email, :string, null: false
      add :dias_anuales, :integer, null: false, default: 22

      timestamps(type: :utc_datetime)
    end

    create unique_index(:empleados, [:email])
  end
end
