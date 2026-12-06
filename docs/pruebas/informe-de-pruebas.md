# Informe de pruebas

**Proyecto:** Gestión de Activos y Help Desk · **Materia:** Calidad de Software, CUN · **Corte:** diciembre de 2026 (Fase 5)

## 1. Alcance

Se probaron las cuatro partes del sistema contra los requisitos de [requisitos.md](../requisitos.md):

| Parte | Tecnología | Qué cubre |
|---|---|---|
| Base de datos | Supabase (PostgreSQL + RLS) | Permisos por rol, reglas de negocio, auditoría |
| Backend | FastAPI (Python) | Usuarios, QR, asignación de tickets, reportes, asignación automática |
| Web | React + Vite | Panel del administrador y, desde el navegador, la parte del técnico y del empleado |
| App | Flutter | Android (técnico y empleado) y Windows (los 3 roles) |

## 2. Resultados

| Nivel | Herramienta | Pruebas | Pasan | Fallan |
|---|---|---|---|---|
| Base de datos (RLS) | SQL contra la BD real | 32 casos | 32 | 0 |
| Backend | pytest | 40 | 40 | 0 |
| Web | Vitest + Testing Library | 33 | 33 | 0 |
| App | flutter test | 45 | 45 | 0 |
| De extremo a extremo (Fase 4) | Script contra el backend y Supabase | 9 comprobaciones | 9 | 0 |
| **Total automático** | | **159** | **159** | **0** |
| Manual | [casos-de-prueba.md](casos-de-prueba.md) | 36 casos (CP-01 a CP-36) | Por ejecutar | — |

Además, en cada cambio pasan sin errores:
- `ruff` (backend).
- `eslint`, `prettier` y el build de producción (web).
- `dart format`, `flutter analyze` y la compilación del APK (app).

## 3. Cobertura de código

| Parte | Líneas cubiertas | Cómo se mide |
|---|---|---|
| Backend | **85 %** (329 de 388 sentencias) | `pytest --cov=app` |
| Web | **65 %** de líneas (61 % de sentencias) | `npm run test:cobertura` |
| App | **41 %** (436 de 1067 líneas) | `flutter test --coverage` |

**Cómo leer estos números:**
- **Backend:** la parte con menos cobertura es `usuarios/service.py` (56 %). Ahí está la llamada real a la API de administración de Supabase, que se prueba con dobles y en el caso manual CP-05.
- **Web y app:** cuentan solo los archivos que cargan las pruebas.
  - Las reglas, los modelos y los componentes clave están cubiertos.
  - Las pantallas completas se cubren con los casos manuales.
  - En la app, la cámara, el escáner y la sesión con Supabase no se pueden simular en pruebas de widgets.
- **Base de datos:** es la capa más importante, porque toda regla de seguridad vive ahí. Tiene un caso por cada permiso y por cada rechazo esperado.

## 4. Defectos encontrados y corregidos

| # | Defecto | Dónde | Cómo se encontró | Corrección |
|---|---|---|---|---|
| 1 | El backend no arrancaba en Vercel: "No module named fastapi" | Despliegue | Revisión del despliegue | Excluir `pyproject.toml` para que Vercel use `requirements.txt` |
| 2 | El celular no conectaba en el APK de producción | App Android | Prueba en el celular | Agregar el permiso de internet al manifiesto |
| 3 | Cualquier error de login decía "contraseña incorrecta" | App | Prueba en el celular | Mensaje distinto según el código del error |
| 4 | La barra de navegación de Android tapaba los botones de abajo | App | Captura del usuario | Respetar el área segura de la pantalla |
| 5 | La web de la Fase 4 no compilaba (propiedades mal escritas) | Web | `npm run build` en la revisión | Corregir los nombres de las propiedades |
| 6 | Las fechas de los mantenimientos salían un día antes | Web y app | Prueba con hora de Colombia (UTC-5) | Leer la fecha como día local, sin pasar por UTC |
| 7 | Riesgo de renderizado infinito en el diálogo de mantenimiento | Web | Revisión de código | Estado inicial desde las propiedades y `key` al montar |
| 8 | El reporte fallaba con equipos sin marca o modelo | Backend | Prueba nueva `test_reportes_resumen_equipo_sin_marca_ni_modelo` | Campos opcionales en el esquema |
| 9 | Las 3 pestañas del técnico se montaban en celulares angostos | App | Revisión de diseño | Menú de pestañas deslizable (CP-30) |
| 10 | Sin conexión, la web mostraba "Failed to fetch" en inglés | Web | Revisión de diseño | Mensaje en español (`api.test.ts`) |
| 11 | En la tabla, el código del equipo se partía en dos líneas en celular | Web | Revisión visual a 390 px | Celdas sin salto de línea y tabla desplazable |

## 5. Riesgos y pendientes

- **Casos manuales:** CP-01 a CP-36 están escritos pero falta ejecutarlos y firmarlos. Lo hace el equipo y anota el resultado en la tabla.
- **Asignación automática (RF-12):** se prueba con dobles en el backend y con el script de extremo a extremo. No hay prueba automática en la web.
- **Carga y rendimiento:** no se hicieron pruebas de carga. El proyecto usa los planes gratuitos de Supabase y Vercel.

## 6. Cómo repetir las pruebas

```bash
# Base de datos (se corre en el editor SQL de Supabase o con psql)
psql "$URI_BD" -f supabase/tests/rls_pruebas.sql

# Backend
cd backend && pip install -r requirements-dev.txt && pytest --cov=app

# Web
cd web && npm ci && npm run lint && npm run test:cobertura && npm run build

# App
cd app && flutter analyze && flutter test --coverage
```

## 7. Conclusión

Las 159 pruebas automáticas pasan y todos los requisitos tienen pruebas asociadas (ver la [matriz de trazabilidad](matriz-trazabilidad.md)). Las reglas de seguridad están en la base de datos, así que se cumplen sin importar desde dónde llegue la petición: web, app o API.

Para cerrar el proyecto falta que el equipo ejecute y firme los 36 casos manuales.
