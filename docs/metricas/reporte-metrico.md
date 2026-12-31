# Reporte métrico

**Proyecto:** Gestión de Activos y Help Desk · **Materia:** Calidad de Software, CUN · **Corte:** 30 de diciembre de 2026

**Versión medida:** rama `main`, commit `521a8a8`. Si se integran más cambios, hay que repetir las mediciones.

## Resumen

| Nivel | Indicador principal | Resultado |
|---|---|---|
| Proyecto | Requisitos funcionales implementados y con pruebas asociadas | 12 de 12 (100 %) |
| Proceso | Pruebas de backend y web que pasan | 87 de 87 (100 %) |
| Proceso | Defectos del informe de pruebas corregidos | 11 de 11 |
| Producto | Complejidad ciclomática promedio por función | 2,5 |
| Producto | Densidad de defectos | 0,72 por cada mil líneas |

## 1. Métricas de proyecto

Miden el avance y el cumplimiento de lo planeado.

| Indicador | Valor |
|---|---|
| Periodo de trabajo registrado en `main` | 1 al 30 de diciembre de 2026 |
| Commits (sin contar uniones) | 67 |
| Pull requests integrados | 23 |
| Requisitos funcionales cubiertos | 12 de 12 |
| Requisitos no funcionales verificados | 6 de 6 |
| Entornos entregados | 3 de 3 (web, Windows y Android) |

### Avance por fase

| Fase | Contenido | Requisitos | Fechas de los commits | Estado |
|---|---|---|---|---|
| 1 | Base de datos y login por roles | RF-01 | 1 de diciembre | Completa |
| 2 | Usuarios, equipos y QR | RF-02 a RF-04 | 3 de diciembre | Completa |
| 3 | Tickets | RF-05 a RF-08 | 3 y 4 de diciembre | Completa |
| 4 | Mantenimientos, historial y dashboard | RF-09 a RF-12 | 5 de diciembre | Completa |
| 5 | Pruebas, documentación y diseño | RNF-USA-01 | 5 de diciembre | Falta ejecutar los casos manuales |
| Documentación | Diagramas UML y referencias | — | 16 al 20 de diciembre | Completa |
| Mejoras finales | Seguridad, contraseñas, menú de acciones y guías de instalación | RNF de seguridad y uso | 20 al 30 de diciembre | Integrada en `main` |

**Limitación:** no se registraron horas estimadas ni horas reales, así que no se puede calcular la desviación de tiempo.

## 2. Métricas de proceso

Miden qué tan bien se construyó y se probó el sistema.

### Pruebas automáticas

| Nivel | Herramienta | Pruebas | Resultado en esta versión |
|---|---|---|---|
| Backend | pytest | 47 | Pasan todas |
| Web | Vitest | 40 | Pasan todas |
| App | flutter test | 44 | No se repitieron para este reporte |
| Base de datos (RLS) | SQL | 33 | El caso 18 debe actualizarse |

El caso 18 comprueba una regla que cambió: antes el administrador no podía cerrar un ticket en proceso y ahora sí. Mientras no se actualice, el archivo se detiene en ese punto.

El [informe de pruebas](../pruebas/informe-de-pruebas.md) registra una versión anterior, con 165 pruebas aprobadas de 165.

**Pruebas manuales:** hay 38 casos escritos (CP-01 a CP-38), pendientes de ejecutar y firmar.

### Cobertura de código

| Parte | Versión anterior | Versión actual | Medida |
|---|---|---|---|
| Backend | 85 % | 75 % | Sentencias (`pytest --cov=app`) |
| Web | 65 % | 61 % | Sentencias (64 % de líneas) |
| App | 41 % | Sin medir de nuevo | Líneas |

La cobertura bajó porque se agregaron funciones de seguridad y de contraseñas más rápido que sus pruebas. La web y la app cuentan solo los archivos que cargan las pruebas.

### Defectos según la actividad en que se detectaron

| Actividad | Defectos | Porcentaje | Números en el informe |
|---|---|---|---|
| Revisión de código, compilación, diseño y despliegue | 6 | 55 % | 1, 5, 7, 9, 10, 11 |
| Prueba funcional | 3 | 27 % | 2, 3, 6 |
| Prueba automática | 1 | 9 % | 8 |
| Uso de la aplicación | 1 | 9 % | 4 |
| **Total** | **11** | **100 %** | |

Más de la mitad de los defectos se encontró en las revisiones, antes de depender de que un usuario los reportara.

Estos son los defectos del informe de pruebas. Aparte, la [revisión de calidad y seguridad](../revision-calidad-seguridad.md) registró 30 hallazgos: 1 crítico, 4 altos, 13 medios y 12 bajos. El crítico, que impedía marcar un ticket como resuelto, está corregido.

**Defecto abierto:** un ticket con seguimiento programado vuelve a la lista de abiertos después de 4 horas y pierde la fecha y el técnico.

### Defectos por componente

| Componente | Defectos |
|---|---|
| Backend | 2 |
| Web | 4 |
| App | 4 |
| Web y app a la vez | 1 |
| **Total** | **11** |

## 3. Métricas de producto

Miden el código fuente, sin contar las pruebas ni los archivos SQL.

### Tamaño y complejidad

La complejidad ciclomática cuenta los caminos posibles dentro de una función. Entre más baja, más fácil es entenderla y probarla. Aquí se toma 10 como límite recomendado.

| Parte | Líneas de código | Funciones | Complejidad promedio | Complejidad máxima |
|---|---|---|---|---|
| Backend (Python) | 1.180 | 75 | 3,3 | 14 |
| Web (TypeScript) | 6.169 | 602 | 2,2 | 19 |
| App (Dart) | 7.975 | 274 | 3,1 | 22 |
| **Total** | **15.324** | **951** | **2,5** | **22** |

| Complejidad | Funciones | Porcentaje |
|---|---|---|
| 1 a 5 (baja) | 847 | 89,1 % |
| 6 a 10 (aceptable) | 80 | 8,4 % |
| 11 a 15 (alta) | 17 | 1,8 % |
| Más de 15 (muy alta) | 7 | 0,7 % |

### Mantenibilidad del backend

Se midió el índice de mantenibilidad con `radon`, que va de 0 a 100 y califica con A los valores superiores a 19.

- Los 22 archivos, sin contar los `__init__.py`, obtuvieron calificación **A**, con un promedio de **81,4**.
- El valor más bajo es `usuarios/service.py`, con **32,5**. También es el archivo con menor cobertura (42 %).

`radon` solo analiza Python, así que este índice no se calculó para la web ni la app.

### Densidad de defectos

11 defectos ÷ 15,324 miles de líneas = **0,72 defectos por cada mil líneas de código**.

Se usan los 11 defectos del informe de pruebas. No incluye los hallazgos de la revisión de seguridad.

## 4. Análisis y mejoras

- **Fortaleza:** el 97 % de las funciones tiene complejidad de 10 o menos, aunque el código creció.
- **Refactorizar:** `calcularRedireccion` (app, 22), `listarTickets` y `AtencionTicket` (web, 19) son las funciones más complejas y conviene dividirlas.
- **Aumentar la cobertura:** la prioridad es la app y `usuarios/service.py` (42 %).
- **Actualizar pruebas:** corregir el caso 18 de la base de datos y volver a generar el informe de pruebas.
- **Completar las pruebas:** falta ejecutar los 38 casos manuales y hacer pruebas de carga.
- **Medir el tiempo:** en un próximo proyecto se deben registrar las horas estimadas y reales desde el inicio.

## 5. Cómo repetir las mediciones

```bash
# Complejidad y tamaño
pip install lizard radon
lizard backend/app -x "*test*"
lizard web/src -x "*test*"
lizard app/lib -x "*test*"

# Mantenibilidad del backend
radon mi backend/app -s

# Pruebas y cobertura
cd backend && pytest --cov=app
cd ../web && npm run test:cobertura
cd ../app && flutter test --coverage

# Commits, sin contar uniones
git log --no-merges --oneline main | wc -l
```
