# Revisión de operatividad y lógica de negocio

**Proyecto:** Gestión de Activos y Help Desk
**Fecha:** 13 de diciembre de 2026
**Alcance:** `supabase/` (esquema, triggers y RLS), `backend/` (FastAPI), `web/` (React) y `app/` (Flutter).
**Método:** lectura del código y de las migraciones. No se ejecutó la base de datos, ni la app, ni pruebas contra Supabase.

Esta revisión no repite los hallazgos de seguridad de `docs/revision-calidad-seguridad.md`. Mira si el sistema **sirve para el día a día de una empresa**: recibir fallas, asignarlas, resolverlas, llevar el inventario y rendir cuentas.

---

## 1. Veredicto

El núcleo está bien construido: el flujo del ticket tiene reglas claras en la base de datos, el QR identifica el equipo, el empleado solo ve lo suyo y el historial del equipo ya une tickets y mantenimientos.

Pero hoy es un **prototipo de help desk para un solo equipo pequeño**, no un sistema listo para una empresa:

- El soporte solo puede entrar por el empleado y su equipo asignado. No hay forma de registrar una falla que llega por teléfono, por correo o sobre un equipo compartido.
- El inventario no se puede corregir después de crear el equipo, no guarda quién lo tuvo antes, ni cuánto costó, ni por qué se dio de baja.
- Nadie recibe un aviso cuando se crea, asigna, resuelve o cierra un ticket.
- No hay vencimientos (SLA), motivo de cierre, reapertura, ni diálogo entre quien reporta y quien atiende.
- No hay importación de inventario ni exportación de informes.

No encontré un fallo crítico de pérdida de datos en esta pasada. Los problemas son de alcance y de operación.

---

## 2. Resumen de hallazgos

| Severidad | Cantidad | IDs |
|---|---|---|
| Alto | 6 | OP-01 a OP-06 |
| Medio | 13 | OP-07 a OP-19 |
| Bajo | 5 | OP-20 a OP-24 |

**Los cinco que más frenan a una empresa:**

1. **OP-01** — solo el empleado puede crear tickets.
2. **OP-02** — solo los empleados pueden tener equipos; no existen equipos compartidos.
3. **OP-03** — un error en el serial o la ubicación no se puede corregir desde la aplicación.
4. **OP-04** — no hay notificaciones; el ticket depende de que alguien mire la pantalla.
5. **OP-06** — se puede devolver o reasignar un equipo con tickets abiertos, y el reporte queda huérfano.

---

## 3. Bloqueantes de operación

### OP-01 · Alto · El administrador y el técnico no pueden crear tickets

**Dónde:** política `tickets_insert_empleado` (`0002`, reforzada en `0016`) y router de tickets (`backend/app/modules/tickets/router.py`).

La política exige `mi_rol() = 'empleado'`, `creado_por = auth.uid()` y que el equipo esté asignado a quien inserta. El backend solo expone asignar, asignar automático y carga de técnicos. No hay endpoint ni pantalla de alta.

**Por qué importa:** en una empresa la mayoría de los casos entran por teléfono, por correo, en persona o los detecta el propio técnico. Hoy el admin no puede registrarlos: tiene que pedirle al empleado que los cree desde su cuenta. Tampoco se puede reportar una falla de una impresora de sala o de un proyector compartido.

**Cómo arreglarlo:**
- Permitir insertar al admin y al técnico, con `creado_por` propio y un campo nuevo `reportado_por` (la persona que informó el problema) y `origen` (`empleado`, `teléfono`, `correo`, `presencial`, `monitoreo`).
- Añadir la pantalla "Nuevo ticket" en web y app.
- En el trigger, validar la propiedad del equipo solo cuando el rol sea `empleado`.

### OP-02 · Alto · Un técnico o un admin no pueden tener un equipo asignado

**Dónde:** `validar_equipo()` (`0004`).

La función exige que `asignado_a` sea un perfil con rol `empleado` y activo. Un técnico con portátil de la empresa, o un admin con su equipo, no se puede registrar como asignado. Los equipos compartidos (proyector, impresora) tampoco tienen un responsable válido.

**Por qué importa:** el inventario no refleja la realidad. Esos equipos quedan "disponibles" para siempre y sin responsable, y nadie puede reportar una falla sobre ellos.

**Cómo arreglarlo:**
- Aceptar cualquier perfil activo como responsable.
- Añadir `es_compartido` y `area_id` (o `ubicacion_id`) para los equipos de sala.
- Si un equipo se usa por varias personas, guardar un responsable y no un dueño exclusivo.

### OP-03 · Alto · Los datos del equipo no se pueden editar

**Dónde:** `EquiposPagina.tsx` y `equipos_admin_pantalla.dart`.

`actualizarEquipo()` existe, pero solo se usa para asignar, devolver, dar de baja o cambiar de estado. No hay botón ni formulario para corregir tipo, marca, modelo, serial, ubicación u observaciones. El detalle tampoco ofrece edición.

**Por qué importa:** un serial mal escrito, una marca equivocada o un cambio de oficina quedan así para siempre. La única salida es entrar a Supabase, algo que un administrador normal no debe hacer.

**Cómo arreglarlo:** reutilizar el formulario de alta en modo edición, con el mismo `EquipoCrear` y validación. El código (`EQ-0001`) sigue bloqueado por el trigger. Registrar el cambio en una tabla de auditoría (OP-21).

### OP-04 · Alto · Nadie recibe un aviso cuando cambia un ticket

**Dónde:** todo el proyecto. No hay envío de correo, notificación push ni resumen diario. Realtime solo refresca la pantalla abierta.

**Por qué importa:**
- El admin no se entera de un ticket nuevo si no está mirando el inicio.
- El técnico no se entera de una asignación.
- El empleado no sabe que su equipo ya está arreglado y que puede recogerlo.

En una empresa esto se traduce en tickets que duermen días.

**Cómo arreglarlo:**
- Correo transaccional (Resend o el proveedor que ya se use) en: ticket creado, asignado, resuelto y cerrado.
- Si se quiere push, notificaciones por usuario en la app.
- Mientras no haya proveedor, un resumen diario al admin con los pendientes.

### OP-05 · Alto · No hay cambio ni recuperación de contraseña

**Dónde:** no existe `resetPasswordForEmail` ni `updateUser({ password })` en web, app ni backend. El manual dice que el administrador la cambia "desde Supabase".

**Por qué importa:**
- La contraseña temporal se entrega una vez y nunca se cambia: si se filtra, sigue sirviendo.
- Un empleado que la olvida depende de que alguien entre a Supabase.
- El administrador no puede restablecerla desde la herramienta.

**Cómo arreglarlo:** pantalla "Mi cuenta" con cambio de contraseña y "Olvidé mi contraseña" con `resetPasswordForEmail`. Marcar la contraseña temporal como provisional y pedir el cambio al primer ingreso.

### OP-06 · Alto · Reasignar o devolver un equipo no mira sus tickets abiertos

**Dónde:** `EquiposPagina.tsx` (acciones `devolver` y `baja`), `equipos_admin_pantalla.dart` y `validar_equipo()`.

Las acciones solo cambian `estado` y `asignado_a`. No comprueban si el equipo tiene tickets en `abierto`, `asignado` o `en_proceso`.

**Qué pasa después:**
- El empleado anterior deja de ver el equipo por RLS, pero sigue viendo el ticket porque es su creador.
- En el ticket, el equipo aparece vacío (`equipo: null`).
- En la web, el botón de historial del ticket lleva a una pantalla que responde "No tienes acceso a este equipo".
- El nuevo responsable recibe un equipo con una falla abierta y sin contexto.

**Cómo arreglarlo:**
- Bloquear la devolución, reasignación y baja mientras existan tickets activos, con un mensaje que diga cuáles.
- Permitir cerrar o transferir esos tickets en la misma operación.
- Guardar el traspaso en el historial de asignaciones (OP-15).

---

## 4. Flujo del ticket

### OP-07 · Medio · El número de ticket no sirve para hablar por teléfono

**Dónde:** `TicketDetallePagina.tsx` muestra `Ticket #{ticket.id.slice(0, 8)}`.

El identificador es un UUID. En pantalla se ven ocho caracteres hexadecimales que cambian, se repiten con el tiempo y nadie dicta bien.

**Cómo arreglarlo:** una secuencia legible por año (`TK-2026-000123`) en la base, mostrada en todas las pantallas y en los correos. El UUID sigue siendo la llave interna.

### OP-08 · Medio · Cerrar no tiene motivo y no se puede reabrir

**Dónde:** `validar_cambio_ticket()` (`0014`), `accionesAdmin()` y el botón "Descartar".

`cerrado` es definitivo. "Descartar" cierra un ticket abierto con la nota genérica "Cerrado sin atender". No hay campo de motivo y no existe reapertura.

**Por qué importa:** si el admin cierra por error, o la falla vuelve a los dos días, el empleado debe crear un ticket nuevo sin relación con el anterior. El historial del equipo pierde la continuidad.

**Cómo arreglarlo:** `motivo_cierre` obligatorio para descartar y para cerrar; transición `cerrado → abierto` solo para admin, registrada en el seguimiento; y un enlace "es recurrente de #…".

### OP-09 · Medio · El empleado no puede aportar pruebas ni conversar

**Dónde:** política `ticket_fotos_insert_tecnico_asignado` y ausencia de tabla de mensajes.

Solo el técnico sube fotos, y solo mientras atiende. El empleado no puede adjuntar una foto de la pantalla rota ni responder a una pregunta del técnico.

**Por qué importa:** el técnico llega sin información, hace viajes innecesarios y el diagnóstico se alarga.

**Cómo arreglarlo:**
- Permitir al empleado subir hasta 2 o 3 fotos al crear y mientras el ticket no esté cerrado.
- Añadir `ticket_mensajes` (autor, texto, interno o visible) con política por ticket.
- Un campo de texto simple ya resuelve la conversación; no hace falta chat en tiempo real.

### OP-10 · Medio · No hay SLA, vencimiento ni alerta de atraso

**Dónde:** `tickets` no tiene `fecha_limite`. `fecha_atencion` y `fecha_seguimiento` son fechas escritas a mano, sin aviso.

**Por qué importa:** una empresa necesita saber qué está vencido y cuánto tarda en responder. Hoy el tablero muestra promedios, pero no incumplimientos ni casos a punto de vencer.

**Cómo arreglarlo:**
- `fecha_limite` calculada al crear según prioridad (por ejemplo 4 h / 24 h / 72 h).
- Vistas "Vencidos" y "Por vencer" para admin y técnico.
- Métricas: primera respuesta, cumplimiento de SLA y tickets reabiertos.

### OP-11 · Medio · El mantenimiento está desconectado del ticket y no tiene plan

**Dónde:** `mantenimientos` y `reporte_resumen()` (`0009`).

No hay `ticket_id`, ni próxima fecha, ni costo, ni repuestos. Registrar un mantenimiento no cambia el estado del equipo; el admin lo cambia aparte. No existe mantenimiento preventivo programado: solo se registra lo que ya se hizo.

**Por qué importa:** no se puede saber qué se gastó en un equipo, ni cuándo toca el próximo preventivo, ni relacionar la reparación con el ticket que la originó.

**Cómo arreglarlo:**
- `ticket_id` opcional al registrar desde un ticket.
- `costo`, `repuestos` y `proximo_mantenimiento` (fecha).
- Vista "Mantenimientos por vencer" y aviso al responsable.
- Decidir si el mantenimiento cambia el estado del equipo; si no, documentarlo en la pantalla.

### OP-12 · Medio · "Disponible" falla con un equipo asignado en mantenimiento, y la app no tiene esa acción

**Dónde:** `CAMBIOS.disponible = { estado: 'disponible' }` en `EquiposPagina.tsx`; `validar_equipo()` exige `asignado_a is null` para `disponible`. En la app, `_acciones` (`equipos_admin_pantalla.dart`) solo ofrece QR, Asignar, Devolver y Baja: no hay Mantenimiento ni Disponible.

**Qué pasa:** un equipo asignado que entra en mantenimiento conserva `asignado_a`. Al pulsar "Disponible", la base responde "Un equipo disponible no puede tener empleado asignado". En la app esa acción ni siquiera existe.

**Cómo arreglarlo:** `disponible` debe enviar también `asignado_a: null` (o pedir confirmación de devolución), y llevar las mismas acciones a la app.

### OP-13 · Medio · Se puede iniciar la atención sin diagnóstico

**Dónde:** `AtencionTicket.tsx` y `validar_cambio_ticket()`.

El botón "Empezar atención" no exige diagnóstico y la base tampoco lo pide para `asignado → en_proceso`. El manual dice que primero se escribe el diagnóstico.

**Por qué importa:** el estado "En proceso" deja de significar "ya hay un diagnóstico" y el admin no sabe si el técnico empezó de verdad.

**Cómo arreglarlo:** exigir diagnóstico al pasar a `en_proceso` (cliente y trigger) o cambiar el manual y llamar al estado "Aceptado". Añadir `iniciado_en` para medir la primera respuesta.

### OP-14 · Medio · El seguimiento solo existe en la web y no avisa a nadie

**Dónde:** `AtencionTicket.tsx` tiene la fecha de seguimiento; `tickets_repositorio.dart` no la envía y la app no tiene campo. Nadie recibe un recordatorio cuando llega esa fecha.

**Por qué importa:** una fecha que solo se ve en una pantalla y no genera aviso se olvida. Además, un técnico que trabaja desde el celular no puede programarla.

**Cómo arreglarlo:** añadir el campo a la app y crear un aviso (correo o tarea del día) cuando la fecha esté cerca o vencida.

---

## 5. Inventario y empresa

### OP-15 · Medio · No hay historial de asignaciones ni acta de entrega

**Dónde:** `equipos.asignado_a` guarda solo el dueño actual. No existe tabla de asignaciones.

Cada reasignación sobrescribe la anterior. No queda quién tuvo el equipo, desde cuándo, ni en qué estado se entregó y se devolvió.

**Por qué importa:** en una empresa el acta de entrega es la prueba de quién responde por el equipo. Sin historial no se puede reclamar un daño ni auditar un faltante.

**Cómo arreglarlo:** tabla `equipo_asignaciones` (`equipo_id`, `perfil_id`, `desde`, `hasta`, `estado_entrega`, `observaciones`, `registrado_por`). El cambio de dueño crea una fila y cierra la anterior. Un PDF de acta es un plus.

### OP-16 · Medio · Faltan datos de compra, garantía y baja

**Dónde:** `equipos` (`0001`).

No hay proveedor, fecha de compra, costo, número de factura, garantía ni vida útil. La baja no guarda motivo ni fecha; solo cambia el estado.

**Por qué importa:** no se puede decidir si conviene reparar o reemplazar, ni responder a contabilidad, ni saber qué equipos están en garantía.

**Cómo arreglarlo:** `proveedor`, `fecha_compra`, `costo`, `garantia_hasta`, `motivo_baja`, `fecha_baja`. Con eso el dashboard puede mostrar costo por equipo y equipos fuera de garantía.

### OP-17 · Medio · Ubicación y área son texto libre

**Dónde:** `equipos.ubicacion` y `perfiles` (sin área ni sucursal).

"Caja 2", "caja2" y "Caja #2" son tres ubicaciones distintas. No se puede filtrar por sede ni ver fallas por área.

**Por qué importa:** los informes por ubicación o departamento son lo primero que pide gerencia.

**Cómo arreglarlo:** catálogo de sucursales y áreas, `area_id` en el perfil y `ubicacion_id` en el equipo. Mantener el texto libre solo como detalle.

### OP-18 · Medio · Sin importación de inventario ni exportación de informes

**Dónde:** no hay lector ni escritor CSV/Excel en web ni app. El único Excel es la guía de estilo.

**Por qué importa:** dar de alta 300 equipos uno por uno no es viable. Y el admin no puede enviar el inventario o los tickets del mes a contabilidad.

**Cómo arreglarlo:**
- Importar CSV de equipos y de usuarios con vista previa y errores por fila.
- Exportar a CSV/PDF: inventario filtrado, tickets del periodo y mantenimientos.

### OP-19 · Medio · Los contadores del inicio se cortan en 500 y mezclan estados

**Dónde:** `InicioPagina.tsx` usa `useTickets()` → `listarTodosLosTickets()` con `limit(500)` y cuenta en el navegador. La tarjeta "En proceso" cuenta `asignado` y `en_proceso`.

**Por qué importa:** con más de 500 tickets los números dejan de ser reales, y el admin no lo sabe. La etiqueta "En proceso" no coincide con el estado que muestra la lista.

**Cómo arreglarlo:** contar en el servidor por estado (`count` con `head`), y separar "Asignados" de "En proceso" o renombrar la tarjeta a "En atención".

---

## 6. Datos, auditoría y escala

### OP-20 · Bajo · Faltan estados de equipo para la vida real

**Dónde:** `estado_equipo` (`0001`).

Solo hay `disponible`, `asignado`, `en_mantenimiento` y `dado_de_baja`. No existen `extraviado`, `robado`, `reservado` ni `prestado`.

**Cómo arreglarlo:** añadir los estados que use la empresa y prohibir la baja sin motivo (OP-16). Un equipo extraviado no es lo mismo que uno dado de baja.

### OP-21 · Bajo · Cambios de equipos y usuarios sin auditoría; borrados duros

**Dónde:** no hay tabla de auditoría. `tickets_delete_admin` permite borrar tickets; los mantenimientos se eliminan desde la web y la app.

**Por qué importa:** se puede borrar la evidencia de un cierre o de una reparación. No queda quién cambió una asignación, un serial o un rol.

**Cómo arreglarlo:** tabla `auditoria` con tabla, fila, acción, autor y cambios; borrado lógico (`eliminado_en`) en tickets y mantenimientos. El borrado físico queda solo para soporte técnico.

### OP-22 · Bajo · El seguimiento del ticket es pobre

**Dónde:** `registrar_evento_ticket()` (`0005`).

Solo registra creación, cambio de estado y cambio de técnico, con notas fijas ("Cambio de estado"). No registra cambios de prioridad, diagnóstico, solución ni cierre con motivo.

**Cómo arreglarlo:** un evento por cada cambio relevante, con nota escrita por el autor. Para el cierre, el motivo (OP-08).

### OP-23 · Bajo · Realtime solo cubre la tabla de tickets

**Dónde:** `0005` agrega solo `tickets` a la publicación.

El historial, los eventos, las fotos y la lista de equipos no se actualizan solos. En el detalle del ticket, el seguimiento puede quedar viejo hasta recargar.

**Cómo arreglarlo:** agregar `ticket_eventos` y `equipos` a la publicación, o invalidar esas consultas cuando llegue un cambio de ticket.

### OP-24 · Bajo · Sin aislamiento por empresa y sin modo sin conexión

**Dónde:** todas las tablas y políticas son globales; no hay `empresa_id`. La app no guarda una cola de reportes.

- **Multiempresa:** si el producto se va a vender a más de una empresa, hoy todo el inventario y los tickets viven juntos. Es una decisión de producto que conviene tomar antes de crecer.
- **Sin conexión:** en bodegas o plantas sin señal, el empleado no puede reportar. Una cola local con reintento resolvería el caso básico.

---

## 7. Lo que ya está bien y conviene no tocar

- Máquina de estados del ticket clara, con reglas en la base y mensajes en español.
- RLS por rol y propiedad; el empleado no ve equipos ni tickets ajenos.
- QR con solo el código; el código no cambia y el escáner no revela equipos de otros.
- Historial del equipo que une tickets y mantenimientos con control de acceso.
- El técnico no cierra ni retrocede; el admin conserva el control.
- Fotos privadas con URL firmada y límite de 5.
- Realtime en tickets para el admin.
- Documentación y pruebas unitarias en las cuatro capas.

---

## 8. Plan sugerido

**Semana 1 — poder operar**
1. OP-01: alta de tickets por admin y técnico, con `origen` y `reportado_por`.
2. OP-02: cualquier perfil activo puede tener equipos; equipos compartidos.
3. OP-03: edición de datos del equipo.
4. OP-06: bloquear devolución, reasignación y baja con tickets activos.
5. OP-12: corregir "Disponible" y llevar las acciones a la app.

**Mes 1 — dejar de perseguir tickets**
6. OP-04: correos de creado, asignado, resuelto y cerrado.
7. OP-05: cambio y recuperación de contraseña.
8. OP-07: número legible de ticket.
9. OP-08: motivo de cierre y reapertura.
10. OP-09: fotos del empleado y mensajes.
11. OP-10: fecha límite y vistas de vencidos.
12. OP-15: historial de asignaciones y acta.
13. OP-18: importar y exportar CSV.
14. OP-19: contadores reales.

**Trimestre — gestionar la empresa**
15. OP-11: mantenimiento ligado al ticket, costo y próximo preventivo.
16. OP-16 / OP-17 / OP-20: compra, garantía, baja, áreas y estados.
17. OP-21 / OP-22 / OP-23: auditoría y seguimiento completo.
18. OP-24: decidir multiempresa y evaluar modo sin conexión.

**Si solo hay tiempo para cinco cambios:** OP-01, OP-02, OP-03, OP-04 y OP-06. Son los que separan "una demo" de "una herramienta que la empresa usa todos los días".

---

## 9. Cómo comprobar cada arreglo

- **OP-01 / OP-02:** crear un ticket desde una cuenta admin para un equipo compartido; debe quedar `abierto` con el autor correcto.
- **OP-03:** corregir el serial de un equipo y verlo en el historial y en el QR (el código no cambia).
- **OP-06:** intentar devolver un equipo con un ticket en proceso; debe rechazarse con un mensaje claro.
- **OP-10:** crear un ticket de prioridad alta y comprobar que aparece en "Por vencer" antes de la fecha límite.
- **OP-15:** reasignar un equipo dos veces y ver las tres filas del historial.
- **OP-18:** importar un CSV con una fila mala y comprobar que las buenas se guardan y la mala se informa.

Las pruebas de base deben correr con `supabase/tests/rls_pruebas.sql` ampliado con estos casos. Hoy ese archivo no se ejecuta en la integración continua.
