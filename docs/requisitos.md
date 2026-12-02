# Requisitos

## Requisitos funcionales

| ID | Descripción | Rol | Prioridad | Fase |
|---|---|---|---|---|
| RF-01 | Iniciar sesión y acceder según rol (admin, técnico, empleado). | Todos | Alta | 1 |
| RF-02 | CRUD de usuarios y perfiles, activación/desactivación. | Admin | Alta | 1 |
| RF-03 | CRUD de equipos con código QR único. | Admin | Alta | 1 |
| RF-04 | Asignar equipo a un empleado y registrar estado. | Admin | Alta | 1 |
| RF-05 | Crear ticket de soporte escaneando/seleccionando equipo. | Empleado | Alta | 1 |
| RF-06 | Asignar técnico a ticket. | Admin | Alta | 1 |
| RF-07 | Atender ticket asignado: cambiar estado permitido y agregar fotos/evidencia. El técnico no retrocede ni cierra tickets. | Técnico | Alta | 1 |
| RF-08 | Cerrar ticket; solo admin puede cerrar. | Admin | Alta | 1 |
| RF-09 | Registrar y consultar mantenimientos de equipos. | Admin, Técnico | Media | 2 |
| RF-10 | Consultar historial de eventos de tickets. | Todos (según permisos) | Media | 2 |
| RF-11 | Dashboard con métricas de tickets y equipos. | Admin | Media | 2 |
| RF-12 | Asignación automática de técnico a tickets (opcional). | Sistema/Admin | Baja | 3 |

## Requisitos no funcionales

| ID | Descripción | Rol | Prioridad | Fase |
|---|---|---|---|---|
| RNF-SEG-01 | Acceso a datos restringido por RLS según rol y propiedad. | Todos | Alta | 0 |
| RNF-SEG-02 | No exponer llaves secretas en frontend ni repositorio. | Sistema | Alta | 0 |
| RNF-SEG-03 | Bucket de fotos privado con políticas de acceso por ticket. | Sistema | Alta | 0 |
| RNF-AUD-01 | Registrar eventos de cambio de estado de tickets con autor y fecha. | Sistema | Alta | 0 |
| RNF-DAT-01 | Integridad referencial y validaciones de negocio en base de datos. | Sistema | Alta | 0 |
