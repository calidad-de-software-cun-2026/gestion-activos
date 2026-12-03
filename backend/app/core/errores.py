# Errores de negocio del backend.
# Capa: core; usada por services y manejador global en main.

from fastapi import Request
from fastapi.responses import JSONResponse


class ErrorDeNegocio(Exception):
    """Representa un error de negocio controlado. Usada por módulos service/router."""

    def __init__(self, detail: str, codigo_http: int = 400):
        self.detail = detail
        self.codigo_http = codigo_http
        super().__init__(detail)


async def manejar_error_de_negocio(_request: Request, exc: ErrorDeNegocio) -> JSONResponse:
    """Convierte ErrorDeNegocio en respuesta HTTP. Registrada en app.main."""

    return JSONResponse(status_code=exc.codigo_http, content={"detail": exc.detail})


def datos_de(respuesta):
    """Devuelve .data de una respuesta de supabase-py. Usada por los services.

    maybe_single().execute() devuelve None (no una respuesta vacía) cuando no hay filas.
    """

    return getattr(respuesta, "data", None) if respuesta is not None else None
