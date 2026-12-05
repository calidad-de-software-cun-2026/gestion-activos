# Casos de prueba manuales

Cada caso indica el requisito que verifica, para la matriz de trazabilidad (ISO/IEC/IEEE 29119).
Quien ejecuta la prueba llena "Resultado obtenido" y "Estado" (Pasó / Falló), con la fecha.

Usuarios de prueba: `admin@prueba.local` (web o Windows), `tecnico@prueba.local` y `tecnico2@prueba.local` (Android), `empleado@prueba.local` (Android). La contraseña la entrega el responsable de Supabase.

## Fase 4: mantenimientos, historial, dashboard y asignación automática

| ID | Requisito | Precondición | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|---|
| CP-20 | RF-09 | Técnico logueado en Android. Equipo EQ-0006 disponible con su QR impreso. | 1. Tocar "Registrar mantenimiento". 2. Escanear el QR de EQ-0006. 3. Elegir "Preventivo", dejar la fecha de hoy y escribir una observación. 4. Guardar. | Aparece "Mantenimiento registrado" y vuelve al inicio. En la pestaña "Mantenimientos" aparece EQ-0006 con la fecha de hoy. | | |
| CP-21 | RF-09 | Técnico logueado en Android, con un ticket asignado. | 1. Abrir el ticket. 2. Tocar "Registrar mantenimiento". 3. Guardar sin cambiar nada. | El formulario abre con "Correctivo" ya marcado y el equipo del ticket. El mantenimiento queda en el historial de ese equipo. | | |
| CP-22 | RF-09 | Admin logueado en la web. | 1. Abrir Equipos → EQ-0001. 2. "Registrar mantenimiento". 3. Elegir a Teresa Técnica, "Correctivo" y la fecha de ayer. 4. Guardar. | El mantenimiento aparece en el historial con Teresa como responsable y la fecha de ayer, sin correrse de día. | | |
| CP-23 | RF-09 | Admin logueado en la web, en el detalle de un equipo. | 1. "Registrar mantenimiento". 2. Escribir a mano una fecha de mañana. 3. Guardar. | No se guarda y aparece "La fecha del mantenimiento no puede ser futura". | | |
| CP-24 | RF-09 | Admin logueado. EQ-0005 está dado de baja. | 1. Abrir el detalle de EQ-0005. | El botón "Registrar mantenimiento" está desactivado y explica que el equipo está dado de baja. | | |
| CP-25 | RF-09 | Admin logueado en Windows, con un mantenimiento en el historial de un equipo. | 1. "Editar" y cambiar las observaciones. 2. Guardar. 3. "Eliminar" y confirmar. | La edición se ve en el historial. Al eliminar, el registro desaparece y aparece "Mantenimiento eliminado". | | |
| CP-26 | RF-10 | Empleado logueado en Android, con EQ-0001 asignado. | 1. En "Mis equipos", tocar "Historial" de EQ-0001. 2. Filtrar por "Tickets". 3. Tocar un ticket. | Ve los mantenimientos del equipo y solo los tickets que él reportó. El ticket abre su detalle. | | |
| CP-27 | RF-10 | Técnico 2 logueado en Android, con un ticket asignado sobre un equipo que tuvo tickets de otro técnico. | 1. Abrir el ticket. 2. "Historial del equipo". | Ve todos los tickets del equipo, incluidos los de otros técnicos con su solución, y los mantenimientos. | | |
| CP-28 | RF-11 | Admin logueado en la web. | 1. En Inicio, revisar "Reportes". 2. Cambiar a "7 días" y a "90 días". 3. Tocar un equipo de "Equipos con más fallas". | Los números cambian con el periodo, la URL guarda `?dias=`, y sin cierres el promedio dice "—". El equipo abre su detalle. | | |
| CP-29 | RF-12 | Admin logueado. Hay un ticket abierto sin técnico. | 1. Abrir el ticket. 2. "Asignar automáticamente". 3. Desactivar a todos los técnicos y repetir con otro ticket abierto. | Queda asignado al técnico con menos tickets activos y aparece "Asignado a …". Sin técnicos activos aparece "No hay técnicos activos" y el ticket sigue abierto. | | |
