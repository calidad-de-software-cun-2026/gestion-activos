# Modelo de datos

## Diagrama entidad-relación

```mermaid
erDiagram
    perfiles ||--o{ equipos : "asignado_a"
    perfiles ||--o{ tickets : "creado_por"
    perfiles ||--o{ tickets : "tecnico_id"
    perfiles ||--o{ tickets : "actualizado_por"
    perfiles ||--o{ ticket_eventos : "autor_id"
    perfiles ||--o{ mantenimientos : "tecnico_id"

    equipos ||--o{ tickets : "equipo_id"
    equipos ||--o{ mantenimientos : "equipo_id"

    tickets ||--o{ ticket_eventos : "ticket_id"
    tickets ||--o{ ticket_fotos : "ticket_id"

    perfiles {
        uuid id PK
        text nombre
        rol_usuario rol
        boolean activo
        timestamptz creado_en
    }

    equipos {
        uuid id PK
        text codigo QR
        text tipo
        text marca
        text modelo
        text serial UK
        text ubicacion
        estado_equipo estado
        uuid asignado_a FK
        timestamptz creado_en
    }

    tickets {
        uuid id PK
        uuid equipo_id FK
        uuid creado_por FK
        uuid tecnico_id FK
        uuid actualizado_por FK
        text descripcion
        prioridad_ticket prioridad
        estado_ticket estado
        text diagnostico
        text solucion
        date fecha_atencion
        timestamptz creado_en
        timestamptz actualizado_en
        timestamptz cerrado_en
    }

    ticket_eventos {
        uuid id PK
        uuid ticket_id FK
        uuid autor_id FK
        estado_ticket estado_anterior
        estado_ticket estado_nuevo
        text nota
        timestamptz creado_en
    }

    ticket_fotos {
        uuid id PK
        uuid ticket_id FK
        text ruta
        timestamptz creado_en
    }

    mantenimientos {
        uuid id PK
        uuid equipo_id FK
        uuid tecnico_id FK
        tipo_mantenimiento tipo
        date fecha
        text observaciones
        timestamptz creado_en
    }
```

## Estados de ticket y transiciones

| Estado | Descripción | Quién puede pasar a este estado | Transición permitida |
|---|---|---|---|
| `abierto` | Ticket creado por empleado. | Empleado (al crear) | Creación: `nuevo -> abierto` |
| `asignado` | Admin asignó técnico. | Admin | `abierto -> asignado` |
| `en_proceso` | Técnico atendiendo. | Técnico asignado | `asignado -> en_proceso` (Regla RF-07) |
| `resuelto` | Técnico resolvió el problema. | Técnico asignado | `en_proceso -> resuelto` (Regla RF-07) |
| `cerrado` | Admin confirma cierre. | Admin | `resuelto -> cerrado` (Regla RF-08) |

Reglas clave:
- **RF-07:** El técnico no retrocede ni cierra tickets. Solo puede: `asignado -> en_proceso` y `en_proceso -> resuelto`.
- **RF-08:** Solo el admin puede cerrar un ticket.
- `cerrado_en` lo establece la base de datos al pasar a `cerrado`; se limpia si sale de `cerrado`. El cliente no puede escribirlo.
- `actualizado_por` siempre es quien hace la petición (`auth.uid()`); el backend con llave secreta lo envía explícito.
- El técnico solo puede modificar `estado`, `diagnostico`, `solucion` y `fecha_atencion` de sus tickets.
- Al crear un ticket desde un cliente, la BD fija `creado_en`, `actualizado_en` y `actualizado_por`.

## Resumen de políticas RLS

| Tabla | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| perfiles | Usuario activo (`mi_rol() is not null`) | Admin | Admin | Admin |
| equipos | Usuario activo | Admin | Admin | Admin |
| tickets | Usuario activo y (`creado_por = auth.uid()` o `tecnico_id = auth.uid()` o admin) | Empleado; `creado_por = auth.uid()`, `estado='abierto'`, `tecnico_id is null` | Técnico asignado (`using` y `with check`, `tecnico_id = auth.uid()`) o admin | Admin |
| ticket_eventos | Si puede ver el ticket (EXISTS sobre tickets, filtrado por RLS) | Nadie (solo trigger) | Nadie | Nadie |
| ticket_fotos | Si puede ver el ticket | Técnico asignado al ticket y ruta `tickets/<ticket_id>/...` | Nadie | Admin |
| mantenimientos | Usuario activo | Admin, o técnico con `tecnico_id = auth.uid()` | Admin | Admin |

Storage (`fotos-tickets`, bucket privado):
- **INSERT:** técnico asignado al ticket de la ruta.
- **SELECT:** quien pueda ver el ticket.
- **DELETE:** admin.

## Reglas de equipos (0004)

- `codigo` lo genera la BD (`EQ-0001`, `EQ-0002`...) y no se puede cambiar: va impreso en el QR (RF-03).
- `estado = 'asignado'` exige `asignado_a`; `asignado_a` solo se permite con estado `asignado` o `en_mantenimiento` (RF-04).
- `asignado_a` debe ser un empleado activo (RF-04).
- Los usuarios no se borran, solo se desactivan, para conservar el historial (RF-02).

## Reglas de tickets (0005)

| Quién | Transición | Para qué |
|---|---|---|
| Admin / backend | abierto → asignado (con técnico) | Asignar (RF-06) |
| Admin / backend | asignado o en_proceso → asignado (otro técnico) | Reasignar (RF-06) |
| Técnico | asignado → en_proceso → resuelto | Atender (RF-07) |
| Admin / backend | resuelto → en_proceso | Devolver al técnico si la solución no sirve |
| Admin / backend | resuelto → cerrado | Cerrar (RF-08) |
| Admin / backend | abierto → cerrado | Descartar un reporte inválido o duplicado (RF-08) |

- `cerrado` es definitivo: nadie modifica un ticket cerrado.
- El técnico asignado debe ser un técnico activo, y no se puede quitar el técnico de un ticket.
- Para pasar a `resuelto` hacen falta `diagnostico` y `solucion`.
- No se reportan fallas de equipos `dado_de_baja`.
- Fotos: solo el técnico asignado, mientras el ticket está `asignado` o `en_proceso`, máximo 5 por ticket (jpg/png de hasta 5 MB).
- Cada asignación, reasignación y cambio de estado queda en `ticket_eventos` con su autor (RNF-AUD-01).
- La tabla `tickets` está en la publicación de Realtime; Realtime respeta RLS.

## Mantenimientos, historial y reportes (0009)

**Mantenimientos (RF-09)**
- Los registran el admin (a nombre de cualquier técnico) y el técnico (solo a su nombre). Solo el admin los edita o borra.
- El responsable (`tecnico_id`) debe ser un técnico activo. La fecha no puede ser futura. No se registran mantenimientos de equipos `dado_de_baja`.
- `registrado_por` y `creado_en` los pone la base de datos. Al editar no cambian el equipo, `registrado_por` ni `creado_en`.
- `observaciones` es opcional, de hasta 1000 caracteres; los espacios sobrantes se quitan.
- Registrar un mantenimiento **no** cambia el estado del equipo: eso lo hace el admin aparte.

**Historial de un equipo (RF-10)**: función `historial_equipo(equipo_id)`.
- Une los mantenimientos y los tickets del equipo, del más reciente al más antiguo. Columnas: `fecha`, `origen` (`mantenimiento` o `ticket`), `tipo` (preventivo/correctivo, o el estado del ticket), `titulo`, `detalle` (observaciones, o la solución o el diagnóstico del ticket), `responsable` y `referencia` (id).
- Admin y técnico ven todo el historial del equipo, incluidos tickets de otros técnicos, para aprovechar soluciones anteriores.
- El empleado solo consulta equipos asignados a él, y de los tickets solo ve los que él creó.

**Resumen para el dashboard (RF-11)**: función `reporte_resumen(dias)`, que devuelve un JSON.
- Contiene: tickets por estado, equipos por estado, pendientes por prioridad, creados y cerrados en el periodo, horas promedio hasta el cierre, mantenimientos del periodo por tipo y los 5 equipos con más tickets.
- Solo la ejecuta `service_role`: el backend la expone en `GET /reportes/resumen` después de comprobar que el usuario es admin.
