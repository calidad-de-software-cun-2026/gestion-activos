# Sistema de gestión de activos y help desk

Sistema para registrar activos, asignarlos, gestionar tickets de soporte con fotos y controlar mantenimientos, con acceso por rol.

## Stack

| Capa                            | Tecnología                                | Carpeta     |
| ------------------------------- | ----------------------------------------- | ----------- |
| Base de datos, auth y archivos  | Supabase (PostgreSQL, Auth, Storage, RLS) | `supabase/` |
| Backend                         | Python 3.12 + FastAPI                     | `backend/`  |
| Web (admin, técnico y empleado) | React 18 + Vite + TypeScript              | `web/`      |
| Móvil (los 3 roles)             | Flutter 3 (Android)                       | `app/`      |
| Escritorio (los 3 roles)        | Flutter 3 (Windows), misma app            | `app/`      |

La guía de estilo visual está en `docs/diseno/guia-estilo-visual.xlsx`.

## Estructura

```
gestion-activos/
├── README.md
├── .gitignore
├── .env.example
├── .github/
│   └── pull_request_template.md
├── docs/
│   ├── requisitos.md
│   ├── modelo-datos.md
│   └── pruebas/
├── supabase/
│   ├── migrations/
│   │   ├── 0001_esquema_inicial.sql
│   │   ├── 0002_rls.sql
│   │   ├── 0003_storage.sql
│   │   ├── 0004_equipos_reglas.sql
│   │   ├── 0005_tickets_reglas.sql
│   │   ├── 0006_fotos_conteo.sql
│   │   ├── 0007_permisos_roles.sql
│   │   ├── 0008_tickets_descripcion.sql
│   │   └── 0009_mantenimientos_historial_reportes.sql
│   │   └── ....
│   ├── tests/
│   │   └── rls_pruebas.sql
│   └── seed.sql
├── backend/
├── web/
└── app/
```

## Documentación

- [Requisitos](docs/requisitos.md) y [modelo de datos](docs/modelo-datos.md)
- [Manual de usuario](docs/manual-de-usuario.md): qué hace cada rol y en qué dispositivo
- Pruebas:
  - [casos de prueba manuales](docs/pruebas/casos-de-prueba.md)
  - [matriz de trazabilidad](docs/pruebas/matriz-trazabilidad.md)
  - [informe de pruebas](docs/pruebas/informe-de-pruebas.md)

## Cómo correr cada parte

### Backend (`backend/`)

1. Copia `backend/.env.example` a `backend/.env` y completa valores.
2. Crea entorno e instala dependencias:

```bash
cd backend
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements-dev.txt   # incluye las de ejecución y las de pruebas
```

3. Ejecuta la API:

```bash
uvicorn app.main:app --reload --port 8000
```

4. Verificaciones:

```bash
ruff check .
pytest
```

### Web (`web/`)

1. Copia `web/.env.example` a `web/.env` y completa valores.
2. Usa Node 20.19 o superior (hay un `.nvmrc` con 22). ESLint 10, Vite 8 y Vitest 5 no corren con Node 18.
3. Instala y ejecuta:

```bash
cd web
npm install
npm run dev
```

4. Verificaciones:

```bash
npm run lint
npm run test
npm run build
```

### App Flutter (`app/`)

1. Copia `app/env.example.json` a `app/env.json` y completa valores.
2. Instala dependencias y ejecuta:

```bash
cd app
flutter pub get
flutter run -d windows --dart-define-from-file=env.json
# o Android:
flutter run -d android --dart-define-from-file=env.json
```

3. Verificaciones:

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

#### Firma del APK de Android

El build de release no usa las llaves de depuración. Antes de compilar, copia
`app/android/key.properties.example` como `app/android/key.properties` y completa
las llaves. Ese archivo y los `.jks` están ignorados por Git. Si faltan, el build
de release falla con un mensaje claro.

## Migraciones

Aplicar en orden sobre una base de datos vacía:

1. `supabase/migrations/0001_esquema_inicial.sql` — esquema, tipos, tablas, índices, triggers.
2. `supabase/migrations/0002_rls.sql` — políticas de Row Level Security.
3. `supabase/migrations/0003_storage.sql` — bucket y políticas de Storage.
4. `supabase/migrations/0004_equipos_reglas.sql` — código automático EQ-0001… y reglas de asignación de equipos.
5. `supabase/migrations/0005_tickets_reglas.sql` — flujo de tickets para todos los roles, límite de fotos y Realtime.
6. `supabase/migrations/0006_fotos_conteo.sql` — corrige la recursión de RLS al contar las fotos de un ticket.
7. `supabase/migrations/0007_permisos_roles.sql` — permisos explícitos de tabla para el backend (service_role); los proyectos nuevos de Supabase no los dan solos.
8. `supabase/migrations/0008_tickets_descripcion.sql` — la descripción de un ticket tiene entre 10 y 1000 caracteres.
9. `supabase/migrations/0009_mantenimientos_historial_reportes.sql` — reglas de mantenimientos, historial de un equipo y resumen para el dashboard.
10. `supabase/migrations/0010_refuerzo_rls.sql` — aislamiento de equipos y mantenimientos por rol.
11. `supabase/migrations/0011_ticket_seguimiento_fecha.sql` — fecha de seguimiento de un ticket.
12. `supabase/migrations/0012_equipo_observaciones.sql` — observaciones del equipo.
13. `supabase/migrations/0013_corregir_reglas_tickets.sql` — restaura las reglas del flujo de tickets.
14. `supabase/migrations/0014_corregir_seguimiento_tickets.sql` — permite resolver tickets y valida las rutas de fotos.
15. `supabase/migrations/0015_proteger_perfiles.sql` — protege al último admin y las reglas de cambio de rol.
16. `supabase/seed.sql` — datos de prueba (requiere usuarios creados previamente en Auth).

Los usuarios de prueba deben crearse antes del seed con la API de administración de Supabase.

17. `supabase/tests/rls_pruebas.sql` — pruebas de seguridad. Corre en una transacción y no deja cambios; al final debe mostrar `TODAS LAS PRUEBAS RLS PASARON`.

## Despliegue

| Parte                         | Dónde                                                    | URL                                        |
| ----------------------------- | -------------------------------------------------------- | ------------------------------------------ |
| Base de datos, Auth y Storage | Supabase (cuenta de la CUN)                              | `https://mljohxcttimsesgshvfc.supabase.co` |
| Backend (FastAPI)             | Vercel, proyecto `gestion-activos-api` (raíz `backend/`) | https://gestion-activos-api.vercel.app     |
| Web (React)                   | Vercel, proyecto `gestion-activos` (raíz `web/`)         | https://gestion-activos-dun.vercel.app     |

Variables de entorno (se configuran en el panel de Vercel, nunca en el repo):

- **Backend:** `SUPABASE_URL`, `SUPABASE_SECRET_KEY` (sensible) y `CORS_ORIGENES` en JSON, por ejemplo `["https://gestion-activos-dun.vercel.app"]`.
- **Web:** `VITE_SUPABASE_URL`, `VITE_SUPABASE_PUBLISHABLE_KEY` y `VITE_API_URL` con la URL del backend.

**CSP de la web:** `web/vercel.json` limita `connect-src` a Supabase y a `https://gestion-activos-api.vercel.app`. Si cambia la URL del backend, actualiza la CSP en el mismo cambio.

**Publicación automática:** cada unión a `main` publica en producción; cada rama con push crea una vista previa. Cada proyecto solo se vuelve a construir si cambió su carpeta (`web/` o `backend/`). En el backend, `index.py` expone la app para Vercel y `.vercelignore` deja fuera `.env`, las pruebas y `pyproject.toml` (si se sube, Vercel lo usa en lugar de `requirements.txt`).

## Convención de ramas y commits

- `main`: lo que funciona y se entrega. `develop`: integración. Una rama por tarea: `feature/tickets-asignar`, `fix/qr-invalido`.
- Nunca se sube directo a `main` ni a `develop`: todo entra por Pull Request con al menos 1 revisión.
- Las llaves van en `.env` (ignorado por Git); en el repo solo va `.env.example`.
- Commits en español con prefijo: `feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`.
- Ejemplos: `chore: estructura del monorepo`, `feat(bd): esquema inicial y RLS`, `docs: requisitos y modelo de datos`.
