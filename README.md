# Sistema de gestión de activos y help desk

Sistema para registrar activos, asignarlos, gestionar tickets de soporte con fotos y controlar mantenimientos, con acceso por rol.

## Stack

- **Base de datos y autenticación:** Supabase (Postgres, Auth, Storage, RLS)
- **Backend:** API (carpeta `backend/`)
- **Web:** Frontend web (carpeta `web/`)
- **App móvil:** Flutter (carpeta `app/`)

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

## Convención de ramas y commits

- Ramas principales: `main` y `develop`.
- Commits en español con prefijo: `feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`.
- Ejemplos: `chore: estructura del monorepo`, `feat(bd): esquema inicial y RLS`, `docs: requisitos y modelo de datos`.
