# Errores de negocio del backend.
# Capa: core; usada por services y manejador global en main.

from fastapi import Request
from fastapi.responses import JSONResponse
from postgrest.exceptions import APIError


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


async def manejar_error_de_bd(_request: Request, exc: APIError) -> JSONResponse:
    """Traduce errores de PostgREST. Registrada en app.main.

    P0001 son las reglas de negocio de los triggers (mensaje en español, pensado para
    el usuario): 409. Cualquier otro error de la BD no se expone: 503.
    """

    if exc.code == "P0001" and exc.message:
        return JSONResponse(status_code=409, content={"detail": exc.message})
    return JSONResponse(
        status_code=503,
        content={"detail": "No se pudo completar la operación en la base de datos"},
    )
