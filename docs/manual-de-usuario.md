# Manual de usuario

Gestión de Activos sirve para llevar el inventario de equipos de una organización y para atender sus fallas: un empleado reporta, un técnico arregla y el administrador supervisa.

## Quién usa qué

| Rol | Dispositivo | Para qué |
|---|---|---|
| **Administrador** | Web (https://gestion-activos-dun.vercel.app), app de Windows o app Android | Gestiona usuarios y equipos, asigna tickets, cierra tickets y ve los reportes |
| **Técnico** | App Android, app de Windows o la web | Atiende los tickets que le asignan y registra mantenimientos |
| **Empleado** | App Android, app de Windows o la web | Ve sus equipos y reporta fallas escaneando el QR |

En la web cada rol ve solo su menú. Si alguien abre una página que no es de su rol, la web lo devuelve a su inicio. Las apps de Windows y Android también sirven para los tres roles.

## Ciclo de vida de un ticket

```
Abierto ──(admin asigna)──► Asignado ──(técnico empieza)──► En proceso ──(técnico resuelve)──► Resuelto ──(admin cierra)──► Cerrado
                                                                ▲                                  │
                                                                └──────(admin lo devuelve)──────────┘
```

- **Abierto:** el empleado lo reportó y nadie lo atiende aún.
- **Asignado:** ya tiene técnico.
- **En proceso:** el técnico está trabajando y escribió su diagnóstico.
- **Resuelto:** el técnico escribió la solución. Espera la revisión del admin.
- **Cerrado:** el admin lo aprobó. Ya nadie lo puede cambiar.

Cada cambio queda en el **seguimiento** del ticket, con quién lo hizo y cuándo.

## Administrador (web, Windows o Android)

**Inicio.** Muestra tres tarjetas:
- **Sin asignar:** tickets abiertos sin técnico.
- **En proceso:** tickets que un técnico está atendiendo.
- **Resueltos por cerrar:** tickets que esperan tu revisión.

Debajo está el **dashboard** de reportes. Puedes ver los últimos 7, 30 o 90 días:
- Tickets creados y cerrados, y el tiempo promedio de cierre.
- Tickets por estado y equipos por estado.
- Pendientes por prioridad y mantenimientos del periodo.
- Los equipos con más fallas. Al tocar uno se abre su detalle.

**Usuarios**
- **Nuevo usuario:** nombre, correo, rol y una **contraseña temporal**. La web propone una; también puedes escribirla, con al menos 8 caracteres. Entrégasela a la persona.
- **Editar:** cambia el nombre o el rol. No puedes cambiar tu propio rol.
- **Desactivar:** la persona ya no puede entrar. No se puede desactivar:
  - a ti mismo;
  - a un empleado con equipos asignados (primero devuelve sus equipos);
  - a un técnico con tickets activos.

**Equipos**
- **Nuevo equipo:** tipo, marca, modelo, serial y ubicación. El código `EQ-0001` se pone solo y no cambia, porque está impreso en el QR.
- **QR:** se descarga o se imprime para pegarlo en el equipo. También hay impresión de varios QR a la vez.
- **Asignar equipo:** a un empleado activo. El equipo pasa a "Asignado".
- **Estados:** también se puede enviar a mantenimiento, marcar disponible, devolver o dar de baja. Dar de baja no se puede deshacer.
- **Detalle del equipo:** muestra el **historial** (mantenimientos y tickets).
  - Desde ahí se registran, editan y eliminan mantenimientos. Eliges el técnico responsable, el tipo (preventivo o correctivo), la fecha y las observaciones.
  - La fecha no puede ser futura.

**Tickets**
- La lista se filtra por estado, prioridad o texto, y se actualiza sola cuando alguien reporta.
- En el detalle, según el estado:
  - **Asignar técnico:** eliges el técnico y ves cuántos tickets activos tiene cada uno.
  - **Asignar automáticamente:** el sistema elige al técnico activo con menos tickets activos.
  - **Reasignar:** pasa el ticket a otro técnico.
  - **Descartar:** cierra un ticket abierto que no procede.
  - **Devolver al técnico** o **Cerrar ticket:** cuando ya está resuelto.

## Técnico (Android)

En el inicio hay tres pestañas. Se cambian tocándolas o **deslizando la pantalla de lado**:

1. **Por atender:** los tickets que te asignaron.
2. **Resueltos:** los que resolviste en los últimos 30 días.
3. **Mantenimientos:** los que registraste en los últimos 30 días.

**Atender un ticket**
1. Ábrelo, escribe el **diagnóstico** y toca **Empezar atención**. Pasa a "En proceso".
2. Agrega hasta **5 fotos** con la cámara o la galería.
3. Escribe la **solución** y toca **Marcar resuelto**.

El técnico no puede devolver un ticket a un estado anterior ni cerrarlo: eso lo hace el admin.

**Registrar un mantenimiento**
- **Desde el inicio:** toca **Registrar mantenimiento** y escanea el QR del equipo.
- **Desde un ticket:** toca **Registrar mantenimiento**. Se abre ya marcado como **correctivo**.

En el formulario eliges el tipo, la fecha y las observaciones. Queda a tu nombre.

**Historial del equipo:** desde un ticket ves todo lo que le ha pasado al equipo, incluidas las soluciones de otros técnicos.

## Empleado (Android)

Dos pestañas, que se cambian tocándolas o deslizando de lado:

1. **Mis equipos:** los equipos que tienes asignados, con su estado.
   - **Reportar falla** abre el formulario para ese equipo.
   - **Historial** muestra sus mantenimientos y los tickets que tú reportaste.
2. **Mis tickets:** tus reportes y en qué estado van. El detalle muestra el seguimiento y la solución.

**Reportar una falla**
1. Toca **Reportar falla**: el botón flotante, o el botón de un equipo en "Mis equipos".
2. Si usaste el botón flotante, escanea el QR pegado en el equipo o toca **Elegir de mis equipos**.
3. Describe la falla con al menos 10 caracteres y elige la prioridad (baja, media o alta).
4. Toca **Enviar**. El administrador lo ve al instante.

No se pueden reportar fallas de equipos dados de baja.

## Técnico y empleado en la web

En la web los técnicos y los empleados hacen lo mismo que en el celular, con el menú arriba (en pantallas pequeñas) o a la izquierda.

- **Técnico:**
  - **Mis tickets**, con las vistas "Por atender" y "Resueltos (30 días)". En el detalle escribe el diagnóstico y la solución y sube fotos desde el computador o el celular.
  - **Mantenimientos**, donde ve los suyos y registra uno nuevo.
- **Empleado:**
  - **Mis equipos**, con "Reportar falla" e "Historial" en cada uno.
  - **Mis tickets**, con las vistas "En curso" y "Cerrados".
  - **Reportar falla**.
- **Sin escáner:** en la web no hay escáner de QR. El equipo se elige de una lista; el técnico además puede buscarlo por código.

## Administrador en el celular

En el celular el admin tiene las mismas secciones, con el menú abajo: **Inicio**, **Equipos**, **Usuarios** y **Tickets**. El número rojo sobre "Tickets" son los tickets sin asignar.
- Las tablas se ven como tarjetas, cada una con sus botones (QR, Asignar, Devolver, Baja, Editar...).
- En el detalle de un ticket, las acciones y los paneles se apilan uno debajo de otro.
- El QR no se guarda como en Windows: **Compartir QR** lo manda a WhatsApp, Drive, el correo o la impresora.
- El botón "atrás" de Android vuelve del detalle a la lista y de la lista al inicio.

## Técnico y empleado en la app de Windows

Las pantallas son las mismas del celular, con dos diferencias porque el computador no tiene cámara:
- **Buscar equipo en lugar de escanear.** El botón "Registrar mantenimiento" (técnico) o "Reportar falla" (empleado) abre un campo para escribir el código impreso debajo del QR, por ejemplo `EQ-0001`. Un lector QR USB también sirve: escribe el código solo.
- **Fotos desde archivo.** En un ticket, el técnico usa **Elegir archivo** para subir fotos del computador (JPG o PNG).

## Preguntas frecuentes

- **"No hay conexión con el servidor".** Revisa el internet del dispositivo y vuelve a intentar.
- **Olvidé mi contraseña.** El administrador la cambia desde Supabase.
- **Me desactivaron.** El administrador puede activarte de nuevo en Usuarios.
