# Instalación en Windows

Esta guía explica cómo instalar la aplicación de escritorio del sistema de gestión de activos. Para saber cómo se usa, consulta el [manual de usuario](manual-de-usuario.md).

## Qué se necesita

- Computador con Windows 10 u 11 de 64 bits.
- Conexión a internet.
- Un usuario creado por el administrador.
- Lector QR USB (opcional). También se puede escribir el código del equipo.

## Pasos

1. Entra a la sección [Releases](https://github.com/calidad-de-software-cun-2026/gestion-activos/releases) del repositorio.
2. En **App de escritorio (Windows)**, descarga `GestionActivos-windows.zip`.
3. Haz clic derecho sobre el archivo y elige **Extraer todo**.
4. Abre la carpeta extraída y ejecuta `gestion_activos.exe`.
5. Inicia sesión con tu correo y contraseña.

No muevas el `.exe` fuera de su carpeta: necesita los archivos que lo acompañan. Si quieres abrirlo desde el escritorio, crea un acceso directo.

## Si Windows muestra una advertencia

Aparece porque la aplicación no tiene un certificado comercial. Comprueba que la descargaste de este repositorio, toca **Más información** y luego **Ejecutar de todas formas**.

## Primer ingreso

El administrador entrega una contraseña temporal. La primera vez, la aplicación pide cambiarla por una de mínimo 12 caracteres, con mayúscula, minúscula, número y un carácter especial.

## Actualizar o desinstalar

- **Actualizar:** cierra la aplicación, descarga el `.zip` nuevo y extráelo en otra carpeta. Después puedes borrar la anterior.
- **Desinstalar:** borra la carpeta de la aplicación. La información del sistema no se pierde, porque está en el servidor.

## Problemas frecuentes

| Problema | Qué hacer |
|---|---|
| El programa no abre | Comprueba que extrajiste todo el `.zip` y que no moviste el `.exe`. |
| "No hay conexión con el servidor" | Revisa el internet e intenta de nuevo. |
| No aparece la opción de usar la cámara | Es normal. En Windows se escribe el código del equipo, como `EQ-0001`, y las fotos se suben desde un archivo. |
| Olvidaste la contraseña | Pide al administrador que la restablezca. |
