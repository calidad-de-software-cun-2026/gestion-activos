# Manual de usuario

El sistema de gestión de activos sirve para llevar el inventario de equipos de una organización y atender sus fallas. El empleado reporta, el técnico arregla y el administrador supervisa.

Para instalar las aplicaciones, consulta la guía de [Windows](instalacion-windows.md) o la de [Android](instalacion-android.md).

## Quién usa el sistema

| Rol | Para qué lo usa |
|---|---|
| **Administrador** | Gestiona usuarios y equipos, asigna y cierra tickets, y consulta los reportes |
| **Técnico** | Atiende los tickets que le asignan y registra mantenimientos |
| **Empleado** | Consulta sus equipos, reporta fallas y sigue el estado de sus reportes |

Los tres roles pueden entrar por la web (https://gestion-activos-dun.vercel.app), la app de Windows o la app de Android. Cada persona ve solo las opciones de su rol.

## Iniciar sesión

1. Escribe tu correo y tu contraseña.
2. Si es tu primer ingreso, el sistema te pide crear una contraseña propia. Debe tener mínimo 12 caracteres, con mayúscula, minúscula, número y un carácter especial.
3. Al terminar, entras a la página de inicio de tu rol.

Si olvidas la contraseña, pide al administrador que la restablezca. Recibirás una temporal y tendrás que cambiarla al entrar.

## Menú de acciones

En las listas, cada fila o tarjeta tiene un botón **⋮**. Tócalo para ver lo que puedes hacer con ese equipo, ticket o usuario. Solo aparecen las acciones permitidas en ese momento.

## Estados de un ticket

Un **ticket** es el reporte de una falla. Pasa por estos estados:

| Estado | Qué significa | Quién lo cambia |
|---|---|---|
| **Abierto** | El empleado reportó la falla y nadie la atiende aún | Empleado, al reportar |
| **Asignado** | Ya tiene un técnico responsable | Administrador |
| **En proceso** | El técnico está trabajando en el equipo | Técnico |
| **Resuelto** | El técnico escribió la solución y espera la revisión | Técnico |
| **Cerrado** | El administrador lo aprobó. Ya no se puede modificar | Administrador |

Si la solución no es correcta, el administrador puede devolver un ticket resuelto al técnico. Cada cambio queda en el **seguimiento**, con la persona, la fecha y la hora.

Hay dos reglas automáticas:
- Un técnico puede tener **máximo 4 tickets activos**.
- Un ticket que pasa **más de 4 horas en proceso** puede volver a "Abierto" para que se asigne de nuevo.

## Administrador

### Inicio
Muestra los tickets sin asignar, en proceso y resueltos. Debajo están los reportes de los últimos 7, 30 o 90 días: tickets creados y cerrados, tiempo promedio de cierre, estado de los equipos y equipos con más fallas.

### Usuarios
- **Nuevo usuario:** escribe el nombre, el correo, el rol y una contraseña temporal. Entrégasela a la persona de forma privada.

Desde el menú **⋮** de cada usuario:
- **Editar:** cambia el nombre o el rol.
- **Restablecer clave:** genera una contraseña temporal nueva. Cópiala antes de cerrar la ventana.
- **Desactivar:** impide que la persona entre. Antes hay que devolver los equipos que tenga asignados o reasignar sus tickets activos.

### Equipos
- **Nuevo equipo:** registra tipo, marca, modelo, serial y ubicación. El sistema crea un código único, como `EQ-0001`.

Desde el menú **⋮** de cada equipo:
- **Ver QR:** abre el código para guardarlo, imprimirlo o compartirlo. Pégalo en el equipo.
- **Asignar o Devolver:** entrega el equipo a un empleado o lo deja disponible.
- **Enviar a mantenimiento o Marcar disponible:** cambia el estado del equipo mientras lo revisan.
- **Dar de baja:** retira el equipo. Sus tickets abiertos se cierran automáticamente, así que revísalo antes de confirmar.
- **Ver detalle:** muestra los datos y el historial del equipo. Ahí puedes editar la información, agregar observaciones y registrar un mantenimiento.

### Tickets
1. Abre un ticket de la lista o usa su menú **⋮**.
2. Elige **Asignar técnico** o **Asignar automáticamente**. La segunda opción escoge al técnico con menos tickets activos.
3. Cuando el técnico lo resuelva, revisa el diagnóstico, la solución y las fotos.
4. Elige **Cerrar ticket** o **Devolver al técnico**.

Si un reporte no procede, puedes usar **Descartar** mientras esté abierto.

## Técnico

### Atender un ticket
1. En **Por atender**, abre el ticket asignado.
2. Toca **Empezar atención**. El ticket pasa a "En proceso".
3. Escribe el **diagnóstico** y la **solución**. Con **Guardar** puedes continuar después.
4. Si hace falta, agrega hasta 5 fotos.
5. Toca **Marcar resuelto**. Desde ese momento no podrás editarlo, salvo que el administrador lo devuelva.

En las apps de Windows y Android aparece un aviso cuando te asignan un ticket, siempre que la aplicación esté abierta.

En la web también puedes marcar **Requiere seguimiento posterior** y elegir una fecha. Mientras esa opción esté activa, no se puede resolver el ticket.

### Registrar un mantenimiento
1. Toca **Registrar mantenimiento**.
2. Identifica el equipo.
3. Elige si es **preventivo** (para evitar fallas) o **correctivo** (para arreglar una falla).
4. Escribe la fecha y las observaciones, y guarda.

## Empleado

### Reportar una falla
1. En **Mis equipos**, abre el menú **⋮** del equipo y elige **Reportar falla**. En Android también puedes escanear su QR.
2. Describe el problema con al menos 10 caracteres.
3. Elige la prioridad: baja, media o alta.
4. Envía el reporte.

Solo puedes reportar fallas de los equipos que tienes asignados. En **Mis tickets** ves el estado y la solución de cada reporte.

## Diferencias entre dispositivos

| Acción | Web | Windows | Android |
|---|---|---|---|
| Identificar un equipo | Se elige de una lista | Se escribe el código o se usa un lector QR USB | Se escanea el QR con la cámara |
| Agregar fotos | Desde un archivo | Desde un archivo | Con la cámara o la galería |
| Programar un seguimiento | Sí | No | No |
| Guardar el QR | Descargar o imprimir | Guardar como imagen | Compartir |

## Problemas frecuentes

| Problema | Qué hacer |
|---|---|
| "No hay conexión con el servidor" | Revisa el internet e intenta de nuevo. |
| No puedo entrar | Comprueba el correo y la contraseña. Si siguen fallando, pide al administrador que revise tu cuenta. |
| No puedo reportar una falla | Comprueba que el equipo esté asignado a ti y no esté dado de baja. |
| No puedo asignar un ticket a un técnico | Puede que ya tenga 4 tickets activos. Elige otro técnico. |
| No puedo marcar un ticket como resuelto | Escribe el diagnóstico y la solución. En la web, desactiva el seguimiento pendiente. |
