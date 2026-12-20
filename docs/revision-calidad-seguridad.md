# Revisión de calidad y seguridad

**Proyecto:** Gestión de Activos y Help Desk
**Fecha:** 13 de diciembre de 2026
**Alcance:** `supabase/` (SQL y RLS), `backend/` (FastAPI), `web/` (React + Vite), `app/` (Flutter Android/Windows), configuración de despliegue y CI.
**Método:** lectura del código y de las migraciones, ejecución de las herramientas disponibles en el equipo. No se modificó código.

Cada hallazgo tiene un identificador (`B-` funcional, `S-` seguridad, `Q-` calidad), una severidad y una recomendación concreta.

---

## 1. Resumen

| Severidad | Cantidad | Hallazgos |
|---|---|---|
| Crítico | 1 | B-01 |
| Alto | 4 | S-01, S-02, S-03, S-04 |
| Medio | 13 | S-05 a S-09, Q-01 a Q-06, B-02, B-03 |
| Bajo | 12 | S-10 a S-14, Q-07 a Q-13 |

**Lo más urgente:** el flujo del técnico no puede terminar (B-01). El técnico no puede marcar un ticket como resuelto en ninguno de los tres clientes. Esto rompe RF-07 y RF-08.

**Lo más riesgoso en seguridad:** el APK de Android se firma con claves de depuración (S-01) y las respuestas tempranas del backend copian cualquier `Origin` junto con `Allow-Credentials: true` (S-02).

---

## 2. Resultados de las herramientas (verificados)

| Herramienta | Comando | Resultado |
|---|---|---|
| Ruff | `ruff check backend` | Pasa sin hallazgos |
| Bandit | `bandit -r backend/app` | 1 hallazgo bajo (B112, `equipos/service.py`) |
| TypeScript | `npx tsc -b` | Pasa sin errores |
| npm audit (producción) | `npm audit --omit=dev` | 0 vulnerabilidades |
| ESLint | `npm run lint` | **Falla**: `TypeError: util.styleText is not a function` |
| pytest | `pytest` | **No ejecutado**: el entorno no tiene las dependencias del backend |
| flutter analyze / test | — | **No ejecutado**: Flutter no está instalado en este equipo |
| SQL de RLS | — | **No ejecutado**: requiere la base de datos real |

La causa del fallo de ESLint está en el equipo, no en el código: Node es `v18.19.1` y ESLint 10 exige `^20.19.0 || ^22.13.0 || >=24` (lo declara su `package.json`). Ver Q-01.

---

## 3. Hallazgos funcionales

### B-01 · Crítico · Un ticket nunca se puede marcar como resuelto

**Ubicación:** `supabase/migrations/0013_corregir_reglas_tickets.sql`, función `validar_cambio_ticket()`, bloque del rol técnico.

```sql
-- Seguimiento (0011): fuera de "en_proceso" el técnico debe programar la fecha.
if new.fecha_seguimiento is null and new.estado <> 'en_proceso' then
  raise exception 'La fecha de seguimiento es obligatoria para el técnico'
    using errcode = 'P0001';
end if;
```

**Evidencia del flujo del cliente:**

- Web (`web/src/modules/tecnico/AtencionTicket.tsx`): al resolver envía `fecha_seguimiento: null` si el técnico no marcó "Requiere seguimiento posterior". Además, el botón se desactiva cuando hay seguimiento. Las dos combinaciones fallan.
- App (`app/lib/features/tickets/data/tickets_repositorio.dart`): `cambiarEstado(id, 'resuelto')` envía solo `{estado}`, con `fecha_seguimiento` en `null`.
- El admin tampoco puede resolver: solo tiene `resuelto → en_proceso/cerrado` y `abierto → cerrado`.

**Impacto:** con la transición `en_proceso → resuelto` y `fecha_seguimiento = null`, el trigger lanza la excepción. El ticket queda en `en_proceso` para siempre y el administrador no puede cerrarlo. RF-07 y RF-08 quedan bloqueados.

**Efecto secundario:** el técnico tampoco puede guardar diagnóstico y solución mientras el ticket está en `asignado`, porque ese estado es distinto de `en_proceso`. Recibe un mensaje ("La fecha de seguimiento es obligatoria") que no explica el problema real.

**Recomendación:** cambiar la regla por una que solo exija la fecha cuando el estado final sea `en_proceso`:

```sql
if new.estado = 'en_proceso' and new.fecha_seguimiento is null then ... end if;
-- y al resolver, limpiar la fecha: if new.estado = 'resuelto' then new.fecha_seguimiento := null; end if;
```

Agregar una prueba automática de la transición completa `asignado → en_proceso → resuelto` contra la base real.

### B-02 · Medio · Reglas de negocio partidas entre backend y base de datos

**Ubicación:** `backend/app/modules/usuarios/service.py` y `supabase/migrations/0002_rls.sql`.
El backend impide que un admin cambie su propio rol o se desactive (S-04 lo detalla). Pero el frontend tiene la llave publicable y la sesión del admin: la misma operación se puede hacer directo contra Supabase REST, donde RLS solo exige "ser admin". Las validaciones de "técnico con tickets activos" y "empleado con equipos" tampoco viven en la base.

**Recomendación:** mover las restricciones a un trigger `before update` sobre `perfiles`, igual que ya se hace con tickets y equipos. Una regla que solo existe en la API no protege la tabla.

### B-03 · Bajo · Rutas de fotos sin control de forma

**Ubicación:** política `ticket_fotos_insert_tecnico_asignado` (`0005`/`0006`).
La validación es `ruta like 'tickets/' || ticket_id || '/%'`. Un valor como `tickets/<id>/../<otro>/foto.jpg` cumple el patrón. El bucket sigue privado, pero la fila puede apuntar a otra carpeta.

**Recomendación:** validar con expresión regular y UUID:
`ruta ~ ('^tickets/' || ticket_id::text || '/[A-Za-z0-9._-]+$')`.

---

## 4. Hallazgos de seguridad

### S-01 · Alto · El APK de release se firma con claves de depuración

**Ubicación:** `app/android/app/build.gradle.kts`:
```kotlin
release { signingConfig = signingConfigs.getByName("debug") }
```
**Impacto:** cualquier persona con la llave de debug de Flutter puede firmar una actualización maliciosa que Android acepta como la misma app. No permite publicar en Play Store ni distribuir de forma segura. También deja el `TODO` del identificador de aplicación.

**Recomendación:** crear un keystore de release, guardarlo fuera del repositorio y usar variables de entorno (`KEYSTORE_PATH`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`). Documentar el procedimiento en el README.

### S-02 · Alto · CORS refleja cualquier origen en las respuestas tempranas

**Ubicación:** `backend/app/main.py`, `_aplicar_cors()`.

```python
origen = request.headers.get("origin")
if origen:
    respuesta.headers["Access-Control-Allow-Origin"] = origen
    respuesta.headers["Access-Control-Allow-Credentials"] = "true"
```

Esta función se usa en 413 y 429, y el endpoint `/salud` agrega la cabecera de seguridad sin pasar por `CORSMiddleware`. Un sitio externo puede leer esas respuestas con credenciales, aunque `CORS_ORIGENES` no lo permita.

**Recomendación:** comparar contra `configuracion.cors_origenes` antes de copiar el origen, o eliminar `_aplicar_cors` y dejar que `CORSMiddleware` sea el único que decida. Quitar `allow_credentials=True` si los clientes usan `Authorization` (con Bearer no se necesita).

### S-03 · Alto · Rate limiting evadible e inútil en producción

**Ubicación:** `backend/app/main.py`.
1. `_ip_cliente()` usa el primer valor de `X-Forwarded-For`. El cliente puede enviar ese encabezado y cambiar de IP en cada petición.
2. El contador vive en un `dict` del proceso. En Vercel cada instancia y cada arranque en frío tiene su propio contador; no hay límite real.
3. El límite es por IP, no por usuario: en una red de la universidad (NAT) todos comparten 100 peticiones/minuto.
4. La limpieza solo corre cuando hay más de 1000 entradas y no hay bloqueo; dos hilos pueden modificar el diccionario a la vez.

**Recomendación:** usar el encabezado confiable del proveedor (Vercel: `x-vercel-forwarded-for` o el último salto de `X-Forwarded-For`), y un almacén compartido (Redis/Upstash). Si no se quiere infraestructura extra, documentar que el límite es solo contra errores del cliente y no es una defensa.

### S-04 · Alto · Un admin puede quitarse el rol, desactivarse o dejar el sistema sin admins

**Ubicación:** política `perfiles_update_admin` (`0002_rls.sql`) y `backend/app/modules/usuarios/service.py`.

El backend bloquea el cambio de rol propio y la desactivación propia, pero la base no. Un admin autenticado puede:
- cambiar su propio rol a `empleado` (pierde el panel);
- desactivarse a sí mismo (ningún admin puede reactivarlo);
- desactivar al último admin restante;
- saltarse las reglas de "técnico con tickets activos" y "empleado con equipos".

**Recomendación:** trigger en `perfiles` que:
1. impida `rol`/`activo` sobre uno mismo;
2. impida dejar cero admins activos (`select count(*) ... where rol='admin' and activo`).

Mantener las comprobaciones del backend como segunda barrera.

### S-05 · Medio · CSP amplia y sin HSTS en la web

**Ubicación:** `web/vercel.json`.

```
connect-src 'self' https://*.supabase.co wss://*.supabase.co https:;
img-src 'self' data: blob: https:;
```
`connect-src https:` permite enviar datos a cualquier host HTTPS; eso anula buena parte del beneficio de la CSP ante un XSS. Falta `Strict-Transport-Security`, `Cross-Origin-Opener-Policy` y `Cross-Origin-Resource-Policy`.

**Recomendación:** limitar `connect-src` a la URL exacta de Supabase y del backend, `img-src` a Supabase Storage, y agregar HSTS (`max-age=31536000; includeSubDomains; preload`) y COOP `same-origin`.

### S-06 · Medio · Tokens de sesión en `localStorage`

**Ubicación:** `web/src/core/supabase.ts` (cliente de supabase-js con su almacenamiento por defecto).
Cualquier XSS puede leer el token y usarlo hasta que expire. La CSP estricta reduce el riesgo, pero S-05 la debilita.

**Recomendación:** evaluar un flujo con cookies `HttpOnly` (requiere backend propio para el intercambio) o, como mínimo, reducir la vida del token y mantener la CSP cerrada. Documentar la decisión.

### S-07 · Medio · Configuración faltante se sustituye en silencio por valores de relleno

**Ubicación:** `web/src/core/supabase.ts` y `app/lib/main.dart`.
```ts
supabaseUrl || 'https://placeholder.supabase.co'
```
```dart
url: supabaseUrl.isEmpty ? 'https://placeholder.supabase.co' : supabaseUrl,
```
En la web, `api.ts` sí falla rápido en producción, pero `supabase.ts` no. En la app, `validarEntorno()` solo revisa `API_URL`; no revisa que `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` existan ni que usen HTTPS.

**Impacto:** un despliegue mal configurado arranca y falla con mensajes de red confusos ("no hay conexión") en lugar de un error claro de configuración.

**Recomendación:** validar las tres variables al arrancar; lanzar un error explícito en release. Validar el esquema `https` de la URL de Supabase.

### S-08 · Medio · La app cierra la sesión ante cualquier error de red

**Ubicación:** `app/lib/features/auth/presentation/sesion_provider.dart`:
```dart
} catch (_) {
  ... await repositorio.cerrarSesion();
}
```
La web distingue error de autenticación de error de red y conserva la sesión. La app no: un corte de internet o un 503 de Supabase saca al usuario y le pide la contraseña otra vez.

**Recomendación:** aplicar la misma regla que en la web: cerrar sesión solo con error de autorización; con error de red, mostrar un aviso y permitir reintentar.

### S-09 · Medio · Fotos huérfanas en Storage

**Ubicación:** `app/lib/features/tickets/data/fotos_repositorio.dart` y `web/src/modules/tecnico/tecnico.api.ts`.
Si la fila de `ticket_fotos` falla (por ejemplo, se alcanzó el límite de 5), el cliente intenta borrar el archivo. Pero las políticas de Storage permiten borrar solo al admin, así que el archivo queda huérfano y consume cuota.

**Recomendación:** permitir al técnico borrar objetos de su propia carpeta `tickets/<id>/` mientras el ticket esté en proceso, o crear una función `security definer` que borre el archivo y la fila juntos.

### S-10 · Bajo · Documentación de la API expuesta en producción

FastAPI publica `/docs`, `/redoc` y `/openapi.json` por defecto. No hay datos sensibles, pero facilita el reconocimiento del backend.

**Recomendación:** `FastAPI(docs_url=None, redoc_url=None, openapi_url=None)` en producción, o protegerlas.

### S-11 · Bajo · Límite de tamaño solo por `Content-Length`

`main.py` rechaza cuerpos mayores a 1 MB leyendo ese encabezado. Un cliente con `Transfer-Encoding: chunked` no lo envía y la comprobación no aplica.

**Recomendación:** limitar el tamaño en el servidor (Vercel) o leer el cuerpo con un tope durante el parseo.

### S-12 · Bajo · Política de contraseñas débil

`UsuarioCrear` exige solo `min_length=8`, sin máximo ni complejidad, y no hay cambio de contraseña ni recuperación desde la aplicación.

**Recomendación:** al menos 12 caracteres, máximo 128, y activar el flujo de recuperación de Supabase Auth.

### S-13 · Bajo · Información del servidor en errores y cabeceras

El backend agrega `sandbox` a la CSP de una API (no aporta) y deja el encabezado `server: uvicorn` visible. Es información menor.

**Recomendación:** limpiar la CSP a `default-src 'none'; frame-ancestors 'none'` y no preocuparse por `server` (lo controla el proveedor).

### S-14 · Bajo · `except Exception` silencioso al cargar una fuente

`backend/app/modules/equipos/service.py`: `try: ... except Exception: continue` (bandit B112). Es intencional, pero oculta fallos reales de Pillow.

**Recomendación:** capturar `OSError` y registrar el resto con `logger.debug`.

---

## 5. Hallazgos de calidad

### Q-01 · Medio · `npm run lint` no funciona con el Node del equipo

ESLint 10.16.0 declara `engines.node: ^20.19.0 || ^22.13.0 || >=24`. El equipo tiene Node 18.19.1 y el formateador `stylish` usa `util.styleText`, que no existe en Node 18. El proyecto no declara `engines` en `web/package.json` ni tiene `.nvmrc`.

**Recomendación:** agregar `"engines": { "node": ">=20.19 <21 || >=22.13" }` y `.nvmrc` con `22`. Documentar el requisito en el README. En CI, fijar la versión con `actions/setup-node`.

### Q-02 · Medio · La integración continua solo compila Windows

`.github/workflows/` tiene un único flujo (`app-windows.yml`). No hay CI para:
- `ruff` y `pytest` del backend;
- `eslint`, `tsc`, `vitest` y `build` de la web;
- `dart format`, `flutter analyze` y `flutter test`;
- el SQL de RLS (`supabase/tests/rls_pruebas.sql`) contra una base de prueba.

El informe de pruebas afirma que 165 pruebas pasan, pero nada lo verifica en cada PR. La regresión de B-01 es justamente el tipo de fallo que una prueba de BD habría detectado.

**Recomendación:** un flujo `calidad.yml` con trabajos por carpeta y filtros `paths`, como ya se hace en el flujo de Windows.

### Q-03 · Medio · Documentación desactualizada

- `README.md` lista migraciones hasta `0009`; existen hasta `0013`.
- `backend/requirements.txt` dice "las que instala el servidor en Render", y el despliegue real es Vercel.
- El README habla de `docs/specs/`, que está en `.gitignore`.

**Recomendación:** actualizar el README en el mismo PR que agrega cada migración, o generar la lista de migraciones con un script.

### Q-04 · Medio · El tipo `Equipo` de la web declara una columna que no existe

`web/src/modules/equipos/equipos.api.ts` define `actualizado_en: string`, pero la tabla `equipos` no tiene esa columna. TypeScript no lo detecta porque el resultado de `select('*')` se convierte con `as Equipo`. Cualquier pantalla futura que use el campo recibirá `undefined`.

**Recomendación:** quitar el campo del tipo, o generar tipos desde el esquema (`supabase gen types typescript`) y usarlos.

### Q-05 · Medio · Consultas sin paginación ni tope

`listarTodosLosTickets`, `listarTodosLosEquipos` y `listar()` de la app traen todas las filas. El layout web vuelve a cargar todos los tickets solo para calcular contadores.

**Recomendación:** usar consultas de conteo (`head: true, count: 'exact'`) para los contadores y mantener un tope con `range`. Repetir en la app.

### Q-06 · Medio · Cada petición valida el token contra Supabase Auth

`backend/app/core/seguridad.py` llama a `auth.get_user(token)` y luego consulta `perfiles` en cada petición. Son dos viajes de red por request, con demora y consumo del límite de Auth.

**Recomendación:** verificar el JWT localmente con la clave pública (JWKS) y cachear el perfil por usuario unos segundos.

### Q-07 · Bajo · Bucle sin tope al listar usuarios de Auth

`listar_usuarios()` recorre páginas de 200 hasta que una devuelve menos. Si la API ignora `per_page` o repite la misma página, el bucle no termina.

**Recomendación:** tope de páginas (por ejemplo, 100) y aviso en el log.

### Q-08 · Bajo · La sesión web clasifica errores por texto

`useSesion.ts` decide si el error es de autenticación con una expresión regular sobre `code` y `message` (`/jwt|token|unauthorized|.../`). Es frágil ante cambios de Supabase.

**Recomendación:** usar solo `status`/`code` conocidos y tratar el resto como error transitorio.

### Q-09 · Bajo · Object URLs sin liberar al imprimir QR

`web/src/modules/equipos/impresionQr.ts` crea `URL.createObjectURL` por etiqueta y no llama a `revokeObjectURL`.

**Recomendación:** liberarlas después de `print()`.

### Q-10 · Bajo · Reglas de lint mínimas

- `ruff` solo activa `E`, `F` e `I`. Faltan `B` (bugbear), `S` (bandit), `UP` y `SIM`.
- ESLint usa `recommended` sin reglas con tipos (`recommended-type-checked`) ni `jsx-a11y`.
- `tsconfig` tiene `strict`, pero `noUnusedLocals` y `noUnusedParameters` están en `false`.
- `analysis_options.yaml` de Flutter usa solo `flutter_lints`, sin `strict-casts` ni `strict-raw-types`.

**Recomendación:** subir el nivel por etapas y arreglar los avisos que aparezcan. Sin CI (Q-02), estas reglas no se aplican solas.

### Q-11 · Bajo · Sin registro estructurado ni identificador de petición

Los errores se registran con `logger.error` y traza (bien), pero no hay `request_id`, ni formato JSON, ni registro de acciones administrativas fuera de los triggers de tickets.

**Recomendación:** agregar un middleware con `X-Request-ID` y un logger JSON; auditar altas y bajas de usuarios y equipos.

### Q-12 · Bajo · Pruebas de seguridad con aserciones amplias

`backend/tests/test_seguridad.py` acepta `401` **o** `403` en la misma aserción. Ese tipo de aserción no detecta un cambio inesperado de comportamiento.

**Recomendación:** fijar el código esperado (HTTPBearer con `auto_error=False` devuelve 401).

### Q-13 · Bajo · Cambios locales sin confirmar

El árbol de trabajo tiene 10 archivos modificados sin commit en `app/` (manifiesto, cliente API, entorno, pantallas). La revisión se hizo sobre ese estado. Conviene confirmarlos o descartarlos antes de comparar contra `main`.

---

## 6. Lo que ya está bien

- RLS activa en todas las tablas y políticas separadas por operación (`0002`, `0010`).
- Funciones `security definer` con `set search_path = ''`; `execute` revocado a `anon` donde corresponde.
- `reporte_resumen` solo para `service_role`.
- Bucket privado, tipos MIME y tamaño limitados, URL firmadas.
- Backend sin llave secreta en el frontend; variables en `.env` ignorado por Git.
- Manejo de errores de BD que no filtra detalles internos (`errores.py`).
- Cabeceras de seguridad en la API y en la web.
- La app guarda la sesión con `flutter_secure_storage` (Keystore/Keychain).
- Reglas de negocio en triggers (tickets, equipos, mantenimientos) con mensajes en español.
- Pruebas unitarias presentes en las cuatro capas y ruff/tsc limpios.

---

## 7. Plan sugerido

**Ahora (antes de entregar):**
1. B-01: corregir la regla de `fecha_seguimiento` y probar el flujo completo.
2. S-02: dejar que `CORSMiddleware` sea el único que responde CORS.
3. S-01: firmar el release con un keystore propio.
4. Q-01: fijar Node 20.19+ / 22.13+ y reparar `npm run lint`.
5. S-04: trigger de auto-protección de admins.

**Corto plazo:**
6. S-03: rate limit confiable (o documentar su alcance).
7. Q-02: CI de calidad para las cuatro capas.
8. S-05, S-06, S-07, S-08: endurecer web y app.
9. B-02, S-09: reglas y limpieza en la base.

**Mediano plazo:**
10. Q-04, Q-05, Q-06: tipos, paginación y caché de identidad.
11. Q-10: reglas de lint más estrictas.
12. S-10 a S-14, Q-07 a Q-13: limpieza y documentación.

---

## 8. Cómo repetir esta revisión

```bash
# Backend
cd backend && ruff check . && bandit -r app && pytest --cov=app

# Web (Node 20.19+ o 22.13+)
cd web && npm ci && npm run lint && npx tsc -b && npm run test && npm run build && npm audit --omit=dev

# App
cd app && dart format --output=none --set-exit-if-changed lib test && flutter analyze && flutter test

# Base de datos
psql "$URI_BD" -f supabase/tests/rls_pruebas.sql
```

---

## 9. Estado de las correcciones (13 de diciembre de 2026)

| ID | Estado | Qué se hizo |
|---|---|---|
| B-01 | Corregido | Migración `0014`: el seguimiento es opcional y se limpia al salir de `en_proceso`. Ya se puede resolver y cerrar un ticket. |
| B-02 | Corregido | Trigger `validar_perfil()` (migración `0015`) con las reglas de rol y equipos/tickets. |
| B-03 | Corregido | La política de fotos exige la ruta exacta con expresión regular. |
| B-04 | Corregido | Migración `0016`: la política de alta de tickets exige que el equipo esté asignado al empleado (doble control con el trigger de `0013`). |
| S-01 | Corregido | Firma de release desde `android/key.properties`; el build falla si falta. Ejemplo y `.gitignore` incluidos. |
| S-02 | Corregido | Se retiró la copia manual de `Origin`; CORS lo decide solo `CORSMiddleware`. |
| S-03 | Corregido | Nuevo `app/core/limites.py`: conteo con candado, poda y solo encabezados del proxy (`x-vercel-forwarded-for`, `x-real-ip`). |
| S-04 | Corregido | Reglas en la base: nadie cambia su rol ni se desactiva; siempre queda un admin activo. |
| S-05 | Corregido | CSP con destinos exactos, HSTS, COOP y CORP en `web/vercel.json`. |
| S-06 | Mitigado | El token sigue en `localStorage` (es el modelo de supabase-js). Se cerró la CSP para reducir el riesgo de XSS. Cambiarlo a cookies exige un backend de sesión. |
| S-07 | Corregido | La web falla al arrancar en producción si falta una variable. La app valida URL y llave de Supabase en release. |
| S-08 | Corregido | La app solo cierra sesión con error de autorización; con error de red avisa y permite reintentar. |
| S-09 | Corregido | Política de Storage para que el técnico borre archivos de la carpeta del ticket que atiende. |
| S-10 | Corregido | `/docs` y `/openapi.json` solo se publican con `HABILITAR_DOCS=true`. |
| S-11 | Mitigado | Se mantiene el control por `Content-Length` y Vercel corta en 4,5 MB. Un límite propio para `chunked` pediría un middleware ASGI aparte. |
| S-12 | Corregido | Contraseña entre 12 y 128 caracteres en backend, web y app. |
| S-13 | Corregido | CSP del backend a `default-src 'none'; frame-ancestors 'none'`. |
| S-14 | Corregido | La carga de fuentes captura `OSError` y registra los errores inesperados. |
| Q-01 | Corregido | `engines` en `package.json`, `.nvmrc` con 22 y README actualizado. |
| Q-02 | Corregido | Nuevo flujo `.github/workflows/calidad.yml` para backend y web. |
| Q-03 | Corregido | README con las migraciones `0010` a `0015` y comentario de Vercel en `requirements.txt`. |
| Q-04 | Corregido | Se quitó `actualizado_en` del tipo `Equipo`. |
| Q-05 | Corregido | Listas con tope de 500 filas y contadores con `count`, no con la lista completa. |
| Q-06 | Corregido | Caché de perfiles de 30 segundos en `seguridad.py` (configurable). |
| Q-07 | Corregido | Tope de 100 páginas al recorrer usuarios de Auth, con aviso en el log. |
| Q-08 | Corregido | La sesión web clasifica solo por `status` y códigos conocidos. |
| Q-09 | Corregido | Se liberan las URLs de objeto después de imprimir. |
| Q-10 | Parcial | Ruff ahora revisa `B`, `UP` y `SIM`; TypeScript activa `noUnusedLocals` y `noUnusedParameters`. Faltan reglas de accesibilidad en ESLint. |
| Q-11 | Parcial | Cada respuesta lleva `X-Request-ID`. Falta el formato JSON de los logs. |
| Q-12 | Corregido | La prueba de credenciales ausentes exige 401. |
| Q-13 | Pendiente | Los cambios de `app/` siguen sin confirmar en Git; no se hizo commit. |

### Comprobaciones ejecutadas tras las correcciones

| Comprobación | Resultado |
|---|---|
| `ruff check .` (backend) | Pasa, con las reglas nuevas |
| `pytest` | 43 pruebas pasan |
| `npm run lint` (Node 22) | Pasa |
| `npx tsc -b` | Pasa |
| `npm run test` | Pasa |
| `npm run build` | Pasa |
| `dart format` / `flutter analyze` / `flutter test` | No ejecutado: Flutter no está instalado en el equipo |
| Pruebas de RLS contra PostgreSQL | No ejecutado: requieren la base real |

La verificación pendiente más importante son las migraciones: aplica 0014, 0015 y 0016 sobre una copia de la base y prueba a mano el flujo del ticket y las reglas de perfiles.
