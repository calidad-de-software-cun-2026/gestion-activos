# Matriz de trazabilidad

Une cada requisito de [requisitos.md](../requisitos.md) con las pruebas que lo verifican. Si un requisito cambia, esta tabla dice qué pruebas revisar.

**Niveles de prueba:**
- **BD (RLS):** casos de `supabase/tests/rls_pruebas.sql`. Simulan cada rol contra la base de datos real.
- **Backend:** `backend/tests/` (pytest).
- **Web:** `web/src/tests/` (Vitest + Testing Library).
- **App:** `app/test/` (flutter test).
- **Manual:** casos CP de [casos-de-prueba.md](casos-de-prueba.md).

## Requisitos funcionales

| Requisito | Qué se verifica | BD (RLS) | Backend | Web | App | Manual |
|---|---|---|---|---|---|---|
| **RF-01** Inicio de sesión por rol | Token válido, usuario activo, rol y dispositivo correctos | — | `test_seguridad.py` (7) | `useSesion.test.ts` (2), `RutaProtegida.test.tsx` (5), `roles.test.tsx` (3) | `redireccion_test.dart` (13), `perfil_test.dart` (1) | CP-01 a CP-04, CP-35, CP-37 |
| **RF-02** Usuarios | Crear, correo repetido, desactivar con reglas, bloqueo de la cuenta | Casos 9, 11 | `test_usuarios.py` (9) | `usuarios.form.test.ts` (1), `useUsuarios.test.tsx` (1) | — | CP-05 a CP-08 |
| **RF-03** Equipos y QR | Código automático, QR legible, estados | — | `test_equipos.py` (3) | `equipos.api.test.ts` (1), `EtiquetaEstado.test.tsx` (1) | `estado_equipo_test.dart` (3), `etiqueta_estado_test.dart` (1) | CP-09, CP-11 |
| **RF-04** Asignar equipo | Solo a empleados activos; el estado concuerda con el empleado | Reglas en BD (0004) | `test_empleado_con_equipos_no_se_desactiva` | — | `Equipo.desdeMapa` | CP-07, CP-10 |
| **RF-05** Reportar falla | Solo a su nombre, mínimo 10 caracteres, sin equipos dados de baja, QR válido | Casos 1, 2, 13, 20, 22 | — | `roles.test.tsx` (2) | `reportar_ticket_test.dart` (1), `codigoDesdeQr` | CP-12 a CP-14, CP-33 |
| **RF-06** Asignar técnico | Solo técnicos activos, estados válidos, carga por técnico | Casos 16, 17 | `test_tickets.py` (10) | `componentes.extra.test.tsx`, `useTickets.test.tsx` | `acciones_admin_test.dart` (4) | CP-15 |
| **RF-07** Atender ticket | El técnico solo avanza, no cierra, diagnóstico y solución obligatorios, fotos | Casos 3, 4, 5, 6, 12, 19, 21 | — | `roles.test.tsx` (3) | `siguienteEstadoTecnico` (2) | CP-16, CP-17, CP-32, CP-36 |
| **RF-08** Cerrar ticket | Solo el admin y solo si está resuelto; nadie edita un ticket cerrado | Casos 5, 7, 14, 15, 18 | — | `accionesAdmin` (2) | `accionesAdmin` | CP-18, CP-19 |
| **RF-09** Mantenimientos | Técnico activo, fecha no futura, sin equipos dados de baja, quién lo registró | Casos 23 a 28 | — | `fase4.test.tsx` (3) | `mantenimientos_test.dart` (4) | CP-20 a CP-25, CP-34 |
| **RF-10** Historial | Lo que ve cada rol en el historial de un equipo | Casos 29, 30, 31 | — | `fase4.test.tsx` (1) | `mantenimientos_test.dart` (3) | CP-26, CP-27 |
| **RF-11** Dashboard | Solo admin, periodos 7/30/90 días, datos vacíos | Caso 32 | `test_reportes.py` (4) | `fase4.test.tsx` (2) | `mantenimientos_test.dart` (1) | CP-28 |
| **RF-12** Asignación automática | Menor carga, desempate por nombre, ticket sin técnico, sin técnicos activos | — | `test_reportes.py` (7) | — | — | CP-29 |

## Requisitos no funcionales

| Requisito | Qué se verifica | Cómo se verifica | Manual |
|---|---|---|---|
| **RNF-SEG-01** Acceso por RLS | Cada rol ve y cambia solo lo suyo | RLS casos 1, 3, 10 y todos los casos "no puede"; backend `test_requiere_rol_*` | CP-03, CP-04 |
| **RNF-SEG-02** Llaves fuera del código | La llave secreta solo existe en el backend | `.gitignore` y `.vercelignore` excluyen `.env*`; la web y la app solo usan la llave publicable; revisión con `git grep` antes de cada entrega | — |
| **RNF-SEG-03** Fotos privadas | Bucket privado; fotos solo de tickets propios y abiertos | RLS caso 21 | CP-16 |
| **RNF-AUD-01** Auditoría de tickets | Cada cambio de estado queda con autor y fecha | RLS casos 8, 17; backend `test_asignar_correcto_incluye_actualizado_por` | CP-15, CP-18 |
| **RNF-DAT-01** Integridad de datos | Claves foráneas y reglas de negocio en la BD | Todos los casos RLS que esperan un rechazo; app `mensaje_error_test.dart` (4) | CP-06, CP-14, CP-23 |
| **RNF-USA-01** Usabilidad | Menús sin texto montado, navegación deslizable, errores en español | App `menu_pestanas_test.dart` (2); web `layout.test.tsx` (2), `api.test.ts` (1) | CP-30, CP-31 |

## Cobertura de requisitos

- **Pruebas automáticas:** los 12 requisitos funcionales y los 6 no funcionales tienen al menos una. La excepción es RNF-SEG-02, que se verifica revisando el repositorio.
- **Casos manuales:** todos los requisitos tienen al menos uno.
