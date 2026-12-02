# Sistema de gestión de activos y help desk

Sistema para registrar activos, asignarlos, gestionar tickets de soporte con fotos y controlar mantenimientos, con acceso por rol.

## Stack

| Capa | Tecnología | Carpeta |
|---|---|---|
| Base de datos, auth y archivos | Supabase (PostgreSQL, Auth, Storage, RLS) | `supabase/` |
| Backend | Python 3.12 + FastAPI | `backend/` |
| Web (administrador) | React 18 + Vite + TypeScript | `web/` |
| Móvil (empleado y técnico) | Flutter 3 (Android) | `app/` |
| Escritorio (administrador) | Flutter 3 (Windows), misma app | `app/` |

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
│   ├── specs/
│   ├── requisitos.md
│   ├── modelo-datos.md
│   └── pruebas/
├── supabase/
│   ├── migrations/
│   │   ├── 0001_esquema_inicial.sql
│   │   ├── 0002_rls.sql
│   │   └── 0003_storage.sql
│   ├── tests/
│   │   └── rls_pruebas.sql
│   └── seed.sql
├── backend/
├── web/
└── app/
```

## Migraciones

Aplicar en orden sobre una base de datos vacía:

1. `supabase/migrations/0001_esquema_inicial.sql` — esquema, tipos, tablas, índices, triggers.
2. `supabase/migrations/0002_rls.sql` — políticas de Row Level Security.
3. `supabase/migrations/0003_storage.sql` — bucket y políticas de Storage.
4. `supabase/seed.sql` — datos de prueba (requiere usuarios creados previamente en Auth).

Los usuarios de prueba deben crearse antes del seed con la API de administración de Supabase.

5. `supabase/tests/rls_pruebas.sql` — pruebas de seguridad (14 casos). Corre en una transacción y no deja cambios; al final debe mostrar `TODAS LAS PRUEBAS RLS PASARON`.

## Convención de ramas y commits

- `main`: lo que funciona y se entrega. `develop`: integración. Una rama por tarea: `feature/tickets-asignar`, `fix/qr-invalido`.
- Nunca se sube directo a `main` ni a `develop`: todo entra por Pull Request con al menos 1 revisión.
- Las llaves van en `.env` (ignorado por Git); en el repo solo va `.env.example`.
- Commits en español con prefijo: `feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`.
- Ejemplos: `chore: estructura del monorepo`, `feat(bd): esquema inicial y RLS`, `docs: requisitos y modelo de datos`.
