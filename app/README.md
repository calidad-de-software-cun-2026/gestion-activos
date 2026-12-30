# App de Windows y Android

Esta carpeta contiene la aplicación de escritorio y la aplicación móvil del sistema de gestión de activos. Las dos se hicieron con **Flutter** y comparten el mismo código, así que muestran la misma información que la web.

## Guías

- [Instalación en Windows](../docs/instalacion-windows.md)
- [Instalación en Android](../docs/instalacion-android.md)
- [Manual de usuario](../docs/manual-de-usuario.md)

## Para desarrolladores

Se necesita [Flutter 3](https://docs.flutter.dev/get-started/install). Para compilar en Windows también hace falta Visual Studio con el componente de C++, y para Android, el SDK de Android.

1. Copia `env.example.json` como `env.json` y completa los valores del proyecto. Ese archivo no se sube al repositorio.
2. Desde la carpeta `app/`, ejecuta:

```bash
flutter pub get

# Probar la aplicación
flutter run -d windows --dart-define-from-file=env.json

# Generar la versión de Windows (solo desde un equipo con Windows)
flutter build windows --release --dart-define-from-file=env.json

# Generar el APK
flutter build apk --release --dart-define-from-file=env.json
```

El APK final puede necesitar una llave de firma, que tampoco se guarda en el repositorio. El [README principal](../README.md) explica la configuración.

La versión de Windows también se genera sin instalar nada, desde la pestaña **Actions** de GitHub, con el flujo **App Windows**.

### Comprobar el código

```bash
flutter analyze
flutter test
```
