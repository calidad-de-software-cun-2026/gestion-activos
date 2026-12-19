# Casos de prueba manuales

Cada caso indica el requisito que verifica. La matriz que une requisitos y pruebas está en [matriz-trazabilidad.md](matriz-trazabilidad.md) (ISO/IEC/IEEE 29119).
Quien ejecuta la prueba llena "Resultado obtenido" y "Estado" (Pasó / Falló), con su nombre y la fecha.

**Usuarios de prueba:**
- `admin@prueba.local` (Ana Admin): web, Windows o Android.
- `tecnico@prueba.local` (Tomás Técnico) y `tecnico2@prueba.local` (Teresa Técnica): Android, Windows o web.
- `empleado@prueba.local`: Android, Windows o web.

La contraseña la entrega el responsable de Supabase.

**Dónde se prueba:**
- Web: https://gestion-activos-dun.vercel.app (los 3 roles)
- Windows: release `ultima-windows` en GitHub.
- Android: el APK de la última versión.

**Ejecutado por:** ______________________ **Fecha:** ____________

## Fase 1: inicio de sesión por roles

| ID | Requisito | Precondición | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|---|
| CP-01 | RF-01 | Ninguna. | 1. Abrir la web. 2. Entrar con el correo y la contraseña del admin. | Entra a "Inicio" con el saludo, las tarjetas de tickets y el dashboard. El menú muestra Inicio, Equipos, Usuarios y Tickets. | | |
| CP-02 | RF-01 | Ninguna. | 1. En la web, escribir el correo del admin con una contraseña equivocada. 2. "Iniciar sesión". | Aparece "Correo o contraseña incorrectos" y se queda en el login. | | |
| CP-03 | RF-01 | Ninguna. | 1. En la web, entrar con `tecnico@prueba.local`. 2. Escribir a mano `/usuarios` en la dirección. | Entra a "Mis tickets" con el menú del técnico (Mis tickets y Mantenimientos). Al abrir `/usuarios` vuelve a "Mis tickets": no ve páginas del admin. | | |
| CP-04 | RF-01 | APK instalado. | 1. En Android entrar como empleado. 2. Cerrar sesión. 3. Entrar como admin. | El empleado ve "Mis equipos" y "Mis tickets". El admin entra a "Inicio" con el menú abajo (Inicio, Equipos, Usuarios, Tickets). | | |

## Fase 2: usuarios y equipos

| ID | Requisito | Precondición | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|---|
| CP-05 | RF-02 | Admin en la web. | 1. Usuarios → "Nuevo usuario". 2. Nombre, un correo nuevo, rol Técnico y una contraseña de 8 o más caracteres. 3. Guardar. 4. Entrar con ese usuario en Android. | El usuario aparece en la lista como activo y puede iniciar sesión en el celular. | | |
| CP-06 | RF-02 | Admin en la web. | 1. Crear un usuario con el correo `empleado@prueba.local`. 2. Intentar con una contraseña de 5 caracteres. | Con el correo repetido aparece "El correo ya existe". Con la contraseña corta: "La contraseña debe tener al menos 8 caracteres". | | |
| CP-07 | RF-02, RF-04 | El empleado tiene equipos asignados. | 1. Usuarios → desactivar al empleado. | No se desactiva: "El empleado tiene equipos asignados; devuelve sus equipos primero". | | |
| CP-08 | RF-02 | Un usuario de prueba sin equipos ni tickets activos. | 1. Desactivarlo. 2. Intentar entrar con él. 3. Volver a activarlo. | Desactivado no puede entrar. Al activarlo de nuevo, entra normal. El admin no puede desactivarse a sí mismo. | | |
| CP-09 | RF-03 | Admin en la web. | 1. Equipos → "Nuevo equipo" con tipo Portátil, marca y serial. 2. Guardar. 3. Abrir su QR, descargarlo e imprimirlo. | El equipo recibe solo un código `EQ-0000` y queda "Disponible". El QR se descarga como `EQ-....png` y se imprime con el código debajo. | | |
| CP-10 | RF-04 | Un equipo disponible. | 1. "Asignar equipo" al empleado de prueba. 2. Entrar como empleado en Android. | El equipo queda "Asignado" con el nombre del empleado, y aparece en "Mis equipos" del celular. | | |
| CP-11 | RF-03 | Un equipo disponible de prueba. | 1. "Dar de baja" y confirmar. 2. Intentar asignarlo. | Pide confirmación. El equipo queda "Dado de baja" y ya no se puede asignar. | | |

## Fase 3: tickets

| ID | Requisito | Precondición | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|---|
| CP-12 | RF-05 | Empleado en Android con un equipo asignado y su QR impreso. Admin con la web abierta. | 1. "Reportar falla". 2. Escanear el QR. 3. Escribir la falla (10 o más caracteres), elegir prioridad y enviar. | El ticket aparece en "Mis tickets" como "Abierto". En la web, el contador de Tickets sube solo, sin recargar. | | |
| CP-13 | RF-05 | Empleado en el formulario de reporte. | 1. Escribir "No sirve" (8 caracteres). | El botón "Enviar" sigue desactivado hasta llegar a 10 caracteres. | | |
| CP-14 | RF-05 | Un equipo dado de baja con QR. | 1. Como empleado, escanear ese QR. | No deja reportar: "No se pueden reportar fallas de un equipo dado de baja". | | |
| CP-15 | RF-06 | Un ticket abierto. | 1. Abrir el ticket en la web. 2. "Asignar técnico" → Tomás. 3. Entrar como Tomás en Android. | El ticket queda "Asignado" y aparece en "Por atender" del técnico. En el seguimiento queda quién lo asignó y cuándo. | | |
| CP-16 | RF-07, RNF-SEG-03 | Técnico con un ticket asignado. | 1. Escribir el diagnóstico y "Empezar atención". 3. Tomar 2 fotos. 4. Escribir la solución y "Marcar resuelto". | Pasa a "En proceso" y luego a "Resuelto". Las fotos se ven en el detalle del admin. Solo se permiten hasta 5 fotos. | | |
| CP-17 | RF-07 | Ticket en proceso sin diagnóstico. | 1. Intentar marcarlo resuelto sin diagnóstico o sin solución. | No se guarda: "Para marcar como resuelto escribe el diagnóstico y la solución". El técnico no tiene botón para cerrar. | | |
| CP-18 | RF-08, RNF-AUD-01 | Un ticket resuelto. | 1. Abrir el ticket en la web. 2. "Cerrar ticket". 3. Revisar el seguimiento. | Queda "Cerrado" y ya no muestra acciones. El seguimiento lista cada cambio con su autor y fecha. | | |
| CP-19 | RF-08 | Otro ticket resuelto. | 1. "Devolver al técnico". | El ticket vuelve a "En proceso" con el mismo técnico para que lo corrija, y queda el registro en el seguimiento. | | |

## Fase 4: mantenimientos, historial, dashboard y asignación automática

| ID | Requisito | Precondición | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|---|
| CP-20 | RF-09 | Técnico en Android. EQ-0006 disponible con su QR impreso. | 1. Tocar "Registrar mantenimiento". 2. Escanear el QR de EQ-0006. 3. "Preventivo", fecha de hoy y una observación. 4. Guardar. | Aparece "Mantenimiento registrado" y vuelve al inicio. En la pestaña "Mantenimientos" aparece EQ-0006 con la fecha de hoy. | | |
| CP-21 | RF-09 | Técnico en Android con un ticket asignado. | 1. Abrir el ticket. 2. "Registrar mantenimiento". 3. Guardar sin cambiar nada. | El formulario abre con "Correctivo" ya marcado y el equipo del ticket. El mantenimiento queda en el historial de ese equipo. | | |
| CP-22 | RF-09 | Admin en la web. | 1. Equipos → EQ-0001. 2. "Registrar mantenimiento". 3. Teresa Técnica, "Correctivo" y la fecha de ayer. 4. Guardar. | El mantenimiento aparece en el historial con Teresa como responsable y la fecha de ayer, sin correrse de día. | | |
| CP-23 | RF-09 | Admin en la web, en el detalle de un equipo. | 1. "Registrar mantenimiento". 2. Escribir a mano la fecha de mañana. 3. Guardar. | No se guarda: "La fecha del mantenimiento no puede ser futura". | | |
| CP-24 | RF-09 | Admin. EQ-0005 está dado de baja. | 1. Abrir el detalle de EQ-0005. | El botón "Registrar mantenimiento" está desactivado y explica que el equipo está dado de baja. | | |
| CP-25 | RF-09 | Admin en Windows, con un mantenimiento en el historial de un equipo. | 1. "Editar" y cambiar las observaciones. 2. Guardar. 3. "Eliminar" y confirmar. | La edición se ve en el historial. Al eliminar, el registro desaparece y aparece "Mantenimiento eliminado". | | |
| CP-26 | RF-10 | Empleado en Android con EQ-0001 asignado. | 1. En "Mis equipos", "Historial" de EQ-0001. 2. Filtrar por "Tickets". 3. Tocar un ticket. | Ve los mantenimientos del equipo y solo los tickets que él reportó. El ticket abre su detalle. | | |
| CP-27 | RF-10 | Teresa en Android, con un ticket asignado sobre un equipo que tuvo tickets de Tomás. | 1. Abrir el ticket. 2. "Historial del equipo". | Ve todos los tickets del equipo, también los de Tomás con su solución, y los mantenimientos. | | |
| CP-28 | RF-11 | Admin en la web. | 1. En Inicio, revisar "Reportes". 2. Cambiar a 7 y a 90 días. 3. Tocar un equipo de "Equipos con más fallas". | Los números cambian con el periodo y la dirección guarda `?dias=`. Sin cierres, el promedio dice "—". El equipo abre su detalle. | | |
| CP-29 | RF-12 | Admin. Hay un ticket abierto sin técnico. | 1. Abrir el ticket. 2. "Asignar automáticamente". 3. Desactivar a todos los técnicos y repetir con otro ticket abierto. | Queda con el técnico que tiene menos tickets activos y aparece "Asignado a …". Sin técnicos activos aparece "No hay técnicos activos" y el ticket sigue abierto. | | |

## Fase 5: diseño y uso en pantallas pequeñas

| ID | Requisito | Precondición | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|---|
| CP-30 | RNF-USA-01 | Técnico en un celular angosto (5 a 6 pulgadas). | 1. Mirar el menú de pestañas. 2. Deslizar el contenido a la izquierda dos veces. 3. Tocar "Por atender". | Las 3 pestañas se leen completas, sin letras montadas. El menú se corre de lado y la píldora azul sigue a la pestaña elegida. El botón flotante no tapa la última fila. | | |
| CP-31 | RNF-USA-01 | Admin en la web desde un celular o una ventana angosta. | 1. Abrir Inicio. 2. Deslizar el menú de arriba. 3. Tocar "Tickets". 4. Mover la tabla de lado. | Arriba aparece un menú de píldoras que se desliza y centra la opción activa. La página entra con una animación suave. La tabla se desplaza de lado y cada código queda en una sola línea. | | |

## Web para técnico y empleado

| ID | Requisito | Precondición | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|---|
| CP-32 | RF-07 | Técnico en la web con un ticket asignado. Una foto JPG en el computador. | 1. Mis tickets → abrir el ticket. 2. Escribir el diagnóstico y "Empezar atención". 3. "Agregar foto". 4. Escribir la solución, "Marcar resuelto" y confirmar. | El ticket pasa a "En proceso" y luego a "Resuelto". La foto aparece en el ticket y el admin la ve. Ya no se puede editar la atención. | | |
| CP-33 | RF-05 | Empleado en la web con EQ-0001 asignado. | 1. Mis equipos → "Reportar falla" en EQ-0001. 2. Escribir "No sirve". 3. Completar la descripción a más de 10 caracteres, prioridad Alta y "Enviar reporte". | Con menos de 10 caracteres el botón sigue desactivado. Al enviar abre el detalle del ticket "Abierto" y el admin lo ve sin recargar. | | |
| CP-34 | RF-09 | Técnico en la web. | 1. Mantenimientos → "Registrar mantenimiento". 2. Buscar `EQ-0003`, elegirlo, "Preventivo" y la fecha de hoy. 3. Guardar. | Aparece "Mantenimiento registrado" y queda en "Mis mantenimientos". Los equipos dados de baja no aparecen en la lista. | | |

## Técnico y empleado en la app de Windows

| ID | Requisito | Precondición | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|---|
| CP-35 | RF-01, RF-05 | App de Windows instalada. Empleado con EQ-0001 asignado. | 1. Entrar como empleado. 2. "Reportar falla". 3. Escribir `impresora` y "Buscar". 4. Escribir `EQ-0001` y "Buscar". 5. Describir la falla y enviar. | Entra a "Mis equipos" (no "Sin acceso"). Con `impresora` aparece "Escribe un código como EQ-0001". Con EQ-0001 abre el formulario y el ticket queda "Abierto". | | |
| CP-36 | RF-07, RF-09 | App de Windows. Técnico con un ticket asignado y una foto JPG en el computador. | 1. Entrar como técnico. 2. Abrir el ticket y "Elegir archivo". 3. "Registrar mantenimiento" desde el inicio y escribir `EQ-0003`. | No aparece el botón "Cámara". La foto se sube al ticket. El código abre el formulario de mantenimiento de EQ-0003. | | |

## Administrador en el celular

| ID | Requisito | Precondición | Pasos | Resultado esperado | Resultado obtenido | Estado |
|---|---|---|---|---|---|---|
| CP-37 | RF-01, RF-03 | APK instalado. Admin en el celular. | 1. Equipos → en EQ-0001 tocar "QR". 2. "Compartir QR". 3. Tocar la tarjeta de EQ-0001. 4. Botón "atrás" de Android dos veces. | Los equipos se ven como tarjetas, sin textos cortados. Se abre el menú de compartir con `EQ-0001.png`. El detalle abre y "atrás" vuelve a Equipos y luego a Inicio. | | |
| CP-38 | RF-06, RF-08 | Admin en el celular. Un ticket "Abierto". | 1. Tickets → abrir el ticket. 2. "Asignar automáticamente". 3. Revisar el seguimiento al final. | Las acciones y los paneles se apilan sin salirse de la pantalla. El ticket pasa a "Asignado" y el seguimiento lo registra. | | |
