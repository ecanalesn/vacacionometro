<h1 align="center">🏖️ Vacacionómetro</h1>

<p align="center"><strong>Las vacaciones y ausencias de la plantilla, sin hojas de cálculo ni cuentas a mano.</strong><br>
Aplicación web en Phoenix LiveView y API REST, hechas con Elixir.</p>

<p align="center">
  <a href="https://github.com/ecanalesn/vacacionometro/actions/workflows/ci.yml"><img src="https://github.com/ecanalesn/vacacionometro/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
</p>

<p align="center">
  <strong><a href="https://vacacionometro.onrender.com">Ver la demo</a></strong><br>
  <sub>Si lleva un rato sin visitas, tarda alrededor de un minuto en despertar.</sub>
</p>

<p align="center">
  <img src="docs/cuadrante.png" alt="Cuadrante de diciembre: las ausencias de cada empleado por días, las solicitudes por revisar y el saldo de vacaciones" width="900">
</p>

Vacacionómetro es una herramienta de recursos humanos: cada empleado pide sus vacaciones, sus asuntos propios o su baja, la persona responsable las aprueba o las rechaza, y la aplicación lleva la cuenta de los días que le quedan a cada uno. Las reglas se aplican siempre en el servidor, así que da igual desde dónde llegue la petición: nunca se aprueban más días de los que tiene un empleado ni dos ausencias a la vez.

## 🎯 Qué hace
- **Empleados** con sus días de vacaciones al año (22 por defecto).
- **Solicitudes** de tres tipos: `vacaciones`, `asuntos_propios` y `baja_medica`.
- Cada solicitud empieza **pendiente** y se **aprueba** o se **rechaza** una sola vez.
- **Saldo de vacaciones** por año: días disfrutados, pendientes de aprobar y disponibles.
- **Filtros** para ver, por ejemplo, todo lo pendiente de revisar o lo de un empleado.

## 🖥️ Pantallas
- **Cuadrante** (`/`): quién falta cada día del mes, las solicitudes por revisar y el saldo de cada empleado.
- **Solicitudes** (`/solicitudes`): listado con filtros por estado y empleado, que se guardan en la URL.
- **Pedir ausencia** (`/solicitudes/nueva`): se abre en una modal y calcula los días laborables y el saldo que quedaría antes de enviarla.
- **Empleados** (`/empleados`): la plantilla con su saldo del año y el alta de empleados.

Las pantallas **se actualizan solas**: si alguien aprueba una solicitud o llega una nueva por la API, cambia en todos los navegadores abiertos. Se adaptan al móvil y al modo oscuro.

<p align="center">
  <img src="docs/pedir-ausencia.png" alt="Modal para pedir una ausencia, con los días laborables y el saldo que quedaría" width="620">
  <img src="docs/movil.png" alt="El cuadrante en un móvil, centrado en el día de hoy" width="212">
</p>

## 📏 Reglas de negocio
- 📅 **Fechas coherentes**: la fecha de fin no puede ser anterior a la de inicio, y las dos tienen que ser del mismo año (el saldo se lleva por año natural).
- 🗓️ **Solo cuentan los días laborables**: de lunes a viernes. Una semana de lunes a domingo son 5 días, y un fin de semana suelto no se puede pedir.
- 🚫 **Sin solapamientos**: un empleado no puede tener dos solicitudes pendientes o aprobadas en las mismas fechas. Las rechazadas no cuentan.
- 💼 **Nunca más días de los que hay**: las vacaciones no pueden superar el saldo disponible. Las pendientes ya reservan sus días, así que aprobar nunca deja el saldo en negativo.
- 🔁 **Una sola revisión**: solo se puede aprobar o rechazar una solicitud pendiente. Si dos personas la revisan a la vez, solo vale la primera.
- 🩺 Las **bajas médicas** y los **asuntos propios** no gastan días de vacaciones.

## 🔌 Endpoints
| Método | Ruta | Qué hace |
|---|---|---|
| `GET` | `/api/empleados` | Lista los empleados |
| `POST` | `/api/empleados` | Da de alta un empleado |
| `GET` | `/api/empleados/:id` | Un empleado |
| `GET` | `/api/empleados/:id/saldo?anio=2027` | Saldo de vacaciones del año (por defecto, el actual) |
| `GET` | `/api/solicitudes?estado=pendiente&empleado_id=1` | Lista las solicitudes (filtros opcionales) |
| `POST` | `/api/solicitudes` | Crea una solicitud |
| `GET` | `/api/solicitudes/:id` | Una solicitud |
| `PATCH` | `/api/solicitudes/:id/aprobar` | Aprueba una solicitud pendiente |
| `PATCH` | `/api/solicitudes/:id/rechazar` | Rechaza una solicitud pendiente |

### ⚠️ Errores
| Código | Cuándo |
|---|---|
| `400` | Un parámetro mal formado (por ejemplo, `?anio=dos mil`) |
| `404` | El empleado o la solicitud no existen |
| `409` | Se intenta aprobar o rechazar una solicitud que ya no está pendiente |
| `422` | Los datos no cumplen las reglas; la respuesta dice qué campo falla y por qué |

## 💬 Ejemplos
Crear una solicitud:

```bash
curl -X POST http://localhost:4000/api/solicitudes \
  -H "Content-Type: application/json" \
  -d '{"solicitud": {"empleado_id": 1, "tipo": "vacaciones", "fecha_inicio": "2027-03-01", "fecha_fin": "2027-03-07", "motivo": "Puente"}}'
```

```json
{
  "data": {
    "id": 6,
    "empleado_id": 1,
    "tipo": "vacaciones",
    "fecha_inicio": "2027-03-01",
    "fecha_fin": "2027-03-07",
    "dias": 5,
    "estado": "pendiente",
    "motivo": "Puente"
  }
}
```

Si se solapa con otra o pide más días de los que quedan, responde `422`:

```json
{
  "errors": {
    "dias": ["supera los días de vacaciones disponibles (3)"]
  }
}
```

Consultar el saldo:

```bash
curl http://localhost:4000/api/empleados/1/saldo?anio=2027
```

```json
{
  "data": {
    "empleado_id": 1,
    "anio": 2027,
    "dias_anuales": 22,
    "dias_disfrutados": 10,
    "dias_pendientes": 5,
    "dias_disponibles": 7
  }
}
```

> 💡 En PowerShell, usa `curl.exe` en lugar de `curl`, o prueba la API con una extensión como REST Client o Thunder Client en VS Code.

## 🧱 Cómo está hecha
- **Elixir + Phoenix**, con **LiveView** para las pantallas y JSON para la API.
- La web y la API usan **el mismo contexto**, así que cumplen las mismas reglas. Cada cambio se avisa por **PubSub** y las pantallas abiertas se refrescan.
- **CSS propio, modales de Bootstrap y sin empaquetador**: no hace falta Node. De Bootstrap solo se carga el CSS de las modales. El JavaScript de LiveView se sirve desde las dependencias.
- **Ecto** con **SQLite**: no hace falta instalar ningún servidor de base de datos.
- Las reglas de negocio están en un **contexto** (`Vacacionometro.Ausencias`), separadas de los controladores, que solo traducen HTTP a llamadas al contexto. Los errores se convierten en respuestas HTTP en un único sitio (`FallbackController`).
- Las comprobaciones contra la base de datos y la inserción van en la **misma transacción**, y el cambio de estado lleva la condición «pendiente» en el propio `UPDATE`.

```
lib/
├── vacacionometro/
│   ├── ausencias.ex              ← contexto: reglas de negocio y saldo
│   ├── demo.ex                   ← modo demo: datos de ejemplo al arrancar
│   └── ausencias/
│       ├── empleado.ex           ← schema y validaciones
│       ├── solicitud.ex          ← schema, validaciones y cálculo de días
│       └── calendario.ex         ← días laborables
└── vacacionometro_web/
    ├── router.ex                 ← rutas de la web y de /api
    ├── live/                     ← pantallas (LiveView)
    ├── components/               ← estructura de página y componentes
    ├── fechas.ex                 ← fechas en español
    └── controllers/              ← controladores, vistas JSON y errores
priv/static/                      ← CSS, JavaScript e icono
priv/repo/
├── migrations/                   ← tablas empleados y solicitudes
└── seeds.exs                     ← datos de ejemplo
test/                             ← tests del contexto, de las pantallas y de los controladores
Dockerfile, render.yaml           ← despliegue
```

## 🚀 Arrancarla en local
Necesitas **Elixir 1.17 o superior** (con Erlang/OTP). En Windows, el instalador está en [elixir-lang.org/install.html](https://elixir-lang.org/install.html#windows).

```bash
mix setup         # instala dependencias, crea la base de datos y carga datos de ejemplo
mix phx.server    # arranca en http://localhost:4000
```

Para empezar de cero con los datos de ejemplo: `mix ecto.reset`.

## ☁️ Publicarla en Render
El repositorio incluye un `Dockerfile` y un `render.yaml` con todo configurado para el plan gratuito:

1. En [Render](https://dashboard.render.com), elige **New → Blueprint** y conecta este repositorio.
2. Confirma el servicio `vacacionometro`. Render genera la clave secreta y publica la web con HTTPS.

Cada `push` a `main` se publica solo cuando pasan los tests.

- Se publica en **modo demo** (`DEMO=true`): carga los datos de ejemplo y avisa de que son ficticios.
- El disco del plan gratuito **se borra en cada reinicio**, y la demo vuelve a los datos de ejemplo.
- Tras 15 minutos sin visitas se duerme, y la siguiente tarda cerca de un minuto en cargar.

Para publicarla en otro sitio, la imagen de Docker se configura con variables de entorno:

| Variable | Para qué sirve |
|---|---|
| `SECRET_KEY_BASE` | Obligatoria. Firma las sesiones; se genera con `mix phx.gen.secret` |
| `PHX_HOST` | Dominio público. En Render se detecta solo |
| `PORT` | Puerto en el que escucha (por defecto, 4000) |
| `DATABASE_PATH` | Archivo de SQLite (por defecto, `/app/data/vacacionometro.db`) |
| `DEMO` | Con `true`, activa el modo demo |

## ✅ Tests
```bash
mix test
```

Hay tests del cálculo de días laborables, de cada regla de negocio del contexto, de las pantallas y de todos los endpoints, incluidas las respuestas de error. Usan fechas fijas, así que dan el mismo resultado se ejecuten el día que se ejecuten. GitHub Actions los pasa en cada `push`, y además construye la imagen de Docker y comprueba que la web y la API responden.

## 🛣️ Próximos pasos
- **Inicio de sesión con roles** (la prioridad): que cada empleado solo vea y pida lo suyo, y solo los responsables puedan aprobar. Ahora mismo la web y la API están abiertas a cualquiera, así que no debe usarse con datos reales.
- **Festivos** nacionales y locales, para que tampoco cuenten como días de vacaciones.
- **Paginación** en los listados.
- Días de vacaciones que **pasan al año siguiente**.

---

<sub>Los datos de ejemplo (`priv/repo/seeds.exs`) son ficticios.</sub>
