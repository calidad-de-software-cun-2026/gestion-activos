# Configuración de logging estructurado JSON para el backend.
# Capa: core/infraestructura; llamada una sola vez al arrancar la app.
#
# Formato de cada línea de log (JSON):
#   {
#     "timestamp": "2025-01-15T10:23:45.123Z",  # ISO-8601 UTC
#     "level":     "INFO",
#     "logger":    "app.modules.tickets.service",
#     "message":   "Ticket asignado",
#     "request_id": "a1b2c3...",                 # propagado vía contextvars
#     "user_id":   "uuid-del-usuario",           # propagado vía contextvars
#     ...campos extra que añada el caller...
#   }
#
# En desarrollo (LOG_FORMAT=text) se usa el formato humano habitual.

import logging
import logging.config
import sys
from contextvars import ContextVar

# Variables de contexto: se propagan automáticamente en cada request sin
# necesidad de pasarlas explícitamente a cada logger.
_request_id_var: ContextVar[str] = ContextVar("request_id", default="")
_user_id_var: ContextVar[str] = ContextVar("user_id", default="")


def set_request_context(*, request_id: str = "", user_id: str = "") -> None:
    """Almacena request_id y user_id en el contexto de la coroutine actual.

    Debe llamarse al inicio de cada request (en el middleware de seguridad).
    """
    _request_id_var.set(request_id)
    _user_id_var.set(user_id)


class _ContextFilter(logging.Filter):
    """Inyecta request_id y user_id de las ContextVars en cada LogRecord."""

    def filter(self, record: logging.LogRecord) -> bool:
        record.request_id = _request_id_var.get()  # type: ignore[attr-defined]
        record.user_id = _user_id_var.get()  # type: ignore[attr-defined]
        return True


def _construir_formatter_json() -> logging.Formatter:
    """Devuelve un formatter JSON usando python-json-logger si está disponible,
    con fallback a un formatter de texto para entornos sin la dependencia."""

    try:
        from pythonjsonlogger.json import JsonFormatter  # type: ignore[import-untyped]

        fmt = JsonFormatter(
            fmt="%(asctime)s %(levelname)s %(name)s %(message)s %(request_id)s %(user_id)s",
            rename_fields={"asctime": "timestamp", "levelname": "level", "name": "logger"},
            datefmt="%Y-%m-%dT%H:%M:%S",
        )
        return fmt
    except ImportError:
        # Fallback gracioso: texto plano con los mismos campos
        return logging.Formatter(
            fmt="%(asctime)s %(levelname)-8s [%(request_id)s] [%(user_id)s] %(name)s — %(message)s",
            datefmt="%Y-%m-%dT%H:%M:%S",
        )


def configurar_logging(nivel: str = "INFO", formato: str = "json") -> None:
    """Configura el sistema de logging global del backend.

    Debe llamarse una sola vez, al inicio de crear_app().

    Args:
        nivel:   Nivel mínimo a registrar ("DEBUG", "INFO", "WARNING", "ERROR").
        formato: "json" para producción, "text" para desarrollo local.
    """
    root = logging.getLogger()
    # Si ya hay handlers, otro sistema (uvicorn, pytest) ya configuró el logging.
    # Solo agregamos el filtro de contexto para no duplicar handlers.
    if root.handlers:
        for handler in root.handlers:
            handler.addFilter(_ContextFilter())
        root.setLevel(nivel)
        return

    handler = logging.StreamHandler(sys.stdout)
    handler.addFilter(_ContextFilter())

    if formato == "json":
        handler.setFormatter(_construir_formatter_json())
    else:
        handler.setFormatter(
            logging.Formatter(
                fmt=(
                    "%(asctime)s %(levelname)-8s [req=%(request_id)s] [usr=%(user_id)s] "
                    "%(name)s — %(message)s"
                ),
                datefmt="%H:%M:%S",
            )
        )

    logging.basicConfig(level=nivel, handlers=[handler])

    # Silenciar librerías muy verbosas que no aportan valor en producción.
    logging.getLogger("uvicorn.access").setLevel(logging.WARNING)
    logging.getLogger("httpcore").setLevel(logging.WARNING)
    logging.getLogger("httpx").setLevel(logging.WARNING)
