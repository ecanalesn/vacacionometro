# Datos de ejemplo. Se cargan con `mix ecto.setup` (o `mix run priv/repo/seeds.exs`).
# Las fechas son del año en curso para que `GET /api/empleados/:id/saldo` muestre datos.
# Se crean con el contexto, así que pasan por las mismas reglas de negocio que la API.

alias Vacacionometro.Ausencias

anio = Date.utc_today().year
fecha = fn mes, dia -> Date.new!(anio, mes, dia) end

{:ok, ana} =
  Ausencias.create_empleado(%{nombre: "Ana García", email: "ana.garcia@ejemplo.com"})

{:ok, luis} =
  Ausencias.create_empleado(%{
    nombre: "Luis Martín",
    email: "luis.martin@ejemplo.com",
    dias_anuales: 23
  })

{:ok, marta} =
  Ausencias.create_empleado(%{nombre: "Marta Ruiz", email: "marta.ruiz@ejemplo.com"})

{:ok, verano_ana} =
  Ausencias.create_solicitud(%{
    empleado_id: ana.id,
    tipo: "vacaciones",
    fecha_inicio: fecha.(8, 1),
    fecha_fin: fecha.(8, 14),
    motivo: "Vacaciones de verano"
  })

{:ok, _} = Ausencias.aprobar_solicitud(verano_ana)

{:ok, _} =
  Ausencias.create_solicitud(%{
    empleado_id: ana.id,
    tipo: "vacaciones",
    fecha_inicio: fecha.(12, 21),
    fecha_fin: fecha.(12, 27),
    motivo: "Navidad"
  })

{:ok, _} =
  Ausencias.create_solicitud(%{
    empleado_id: luis.id,
    tipo: "asuntos_propios",
    fecha_inicio: fecha.(4, 14),
    fecha_fin: fecha.(4, 16),
    motivo: "Mudanza"
  })

{:ok, baja_marta} =
  Ausencias.create_solicitud(%{
    empleado_id: marta.id,
    tipo: "baja_medica",
    fecha_inicio: fecha.(2, 2),
    fecha_fin: fecha.(2, 8)
  })

{:ok, _} = Ausencias.aprobar_solicitud(baja_marta)

{:ok, julio_marta} =
  Ausencias.create_solicitud(%{
    empleado_id: marta.id,
    tipo: "vacaciones",
    fecha_inicio: fecha.(7, 1),
    fecha_fin: fecha.(7, 10)
  })

{:ok, _} = Ausencias.rechazar_solicitud(julio_marta)

IO.puts("Datos de ejemplo cargados: 3 empleados y 5 solicitudes (año #{anio}).")
