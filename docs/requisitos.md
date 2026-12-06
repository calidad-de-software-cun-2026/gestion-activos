# Requisitos

## Requisitos funcionales

| ID | Descripción | Rol | Prioridad | Fase |
|---|---|---|---|---|
| RF-01 | Iniciar sesión y acceder según rol (admin, técnico, empleado). | Todos | Alta | 1 |
| RF-02 | CRUD de usuarios y perfiles, activación/desactivación. | Admin | Alta | 2 |
| RF-03 | CRUD de equipos (código, tipo, marca, modelo, serial, ubicación) con código QR único. | Admin | Alta | 2 |
| RF-04 | Asignar equipo a un empleado y registrar estado. | Admin | Alta | 2 |
| RF-05 | Crear ticket de soporte escaneando/seleccionando equipo. | Empleado | Alta | 3 |
| RF-06 | Asignar técnico a ticket. | Admin | Alta | 3 |
| RF-07 | Atender ticket asignado: registrar diagnóstico, solución y fecha de atención, cambiar estado permitido y agregar fotos. El técnico no retrocede ni cierra tickets. | Técnico | Alta | 3 |
| RF-08 | Cerrar ticket; solo admin puede cerrar. | Admin | Alta | 3 |
| RF-09 | Registrar (preventivo/correctivo) y consultar mantenimientos de equipos. | Admin, Técnico | Media | 4 |
| RF-10 | Consultar historial de un equipo (mantenimientos + tickets) y el seguimiento de estados de cada ticket. | Todos (según permisos) | Media | 4 |
| RF-11 | Dashboard con métricas de tickets y equipos. | Admin | Media | 4 |
| RF-12 | Asignación automática de técnico a tickets (opcional). | Sistema/Admin | Baja | 4 |

## Requisitos no funcionales

| ID | Descripción | Rol | Prioridad | Fase |
|---|---|---|---|---|
| RNF-SEG-01 | Acceso a datos restringido por RLS según rol y propiedad. | Todos | Alta | 0 |
| RNF-SEG-02 | No exponer llaves secretas en frontend ni repositorio. | Sistema | Alta | 0 |
| RNF-SEG-03 | Bucket de fotos privado con políticas de acceso por ticket. | Sistema | Alta | 0 |
| RNF-AUD-01 | Registrar eventos de cambio de estado de tickets con autor y fecha. | Sistema | Alta | 0 |
| RNF-DAT-01 | Integridad referencial y validaciones de negocio en base de datos. | Sistema | Alta | 0 |
| RNF-USA-01 | Interfaz legible en celular, web y escritorio: menús sin textos montados, navegación deslizable en pantallas pequeñas y mensajes de error en español. | Todos | Media | 5 |

La columna **Fase** sigue el plan técnico: 1 login por roles · 2 usuarios y equipos · 3 tickets · 4 mantenimientos, historial y dashboard · 5 cierre: pruebas, documentación y diseño.
