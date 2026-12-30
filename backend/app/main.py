# Punto de entrada de la API FastAPI.
# Capa: aplicación; registra CORS, salud, manejadores y routers.

from uuid import uuid4

from fastapi import FastAPI, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from postgrest.exceptions import APIError

from app.core.config import obtener_configuracion
from app.core.errores import ErrorDeNegocio, manejar_error_de_bd, manejar_error_de_negocio
from app.core.limites import LimitadorPeticiones
from app.core.logging_config import configurar_logging, set_request_context
from app.modules.auth.router import router as auth_router
from app.modules.equipos.router import router as equipos_router
from app.modules.reportes.router import router as reportes_router
from app.modules.tickets.router import router as tickets_router
from app.modules.usuarios.router import router as usuarios_router

# 100 peticiones por minuto y por IP. Suficiente para el uso normal de un cliente.
VENTANA_RATE_LIMIT = 60
LIMITE_PETICIONES = 100
TAMANO_MAXIMO_CUERPO = 1024 * 1024
RUTA_SALUD = "/salud"


def _ip_cliente(request: Request, confiar_headers_proxy: bool) -> str:
    """Devuelve la IP del cliente. Solo confía en headers de proxy si se habilita."""

    if confiar_headers_proxy:
        for encabezado in ("x-vercel-forwarded-for", "x-real-ip", "x-forwarded-for"):
            valor = request.headers.get(encabezado)
            if valor:
                return valor.split(",")[0].strip()

    return request.client.host if request.client else "desconocida"


def _aplicar_cabeceras_seguridad(request: Request, respuesta, request_id: str) -> None:
    """Aplica cabeceras de seguridad a cualquier respuesta (incluidas las de error)."""

    if request.url.scheme == "https":
        respuesta.headers["Strict-Transport-Security"] = (
            "max-age=31536000; includeSubDomains"
        )

    # La API solo devuelve JSON o PNG: no necesita cargar nada.
    respuesta.headers["Content-Security-Policy"] = (
        "default-src 'none'; frame-ancestors 'none'"
    )
    respuesta.headers["X-Content-Type-Options"] = "nosniff"
    respuesta.headers["X-Frame-Options"] = "DENY"
    respuesta.headers["Referrer-Policy"] = "no-referrer"
    respuesta.headers["Permissions-Policy"] = "geolocation=(), microphone=(), camera=()"
    respuesta.headers["X-Request-ID"] = request_id


def _respuesta_error(request: Request, codigo: int, detalle: str, request_id: str):
    """Construye un JSON de error con cabeceras de seguridad."""

    respuesta = JSONResponse(status_code=codigo, content={"detail": detalle})
    _aplicar_cabeceras_seguridad(request, respuesta, request_id)
    return respuesta


def _cuerpo_demasiado_grande(request: Request) -> bool:
    """Comprueba tamaño declarado del cuerpo (defensa rápida)."""

    contenido_largo = request.headers.get("content-length")
    if not contenido_largo:
        return False
    try:
        return int(contenido_largo) > TAMANO_MAXIMO_CUERPO
    except ValueError:
        return False


def _content_length_invalido(request: Request) -> bool:
    contenido_largo = request.headers.get("content-length")
    if not contenido_largo:
        return False
    try:
        int(contenido_largo)
        return False
    except ValueError:
        return True


async def _cuerpo_excede_limite(request: Request, maximo: int) -> bool:
    """Valida tamaño de cuerpo. Si lee el stream (chunked/sin length), lo reinyecta."""

    if _cuerpo_demasiado_grande(request):
        return True

    # Con Content-Length válido y dentro del límite, no consumimos el body.
    if request.headers.get("content-length") and not _content_length_invalido(request):
        return False

    # Sin Content-Length (chunked) o header inválido: leer acotado y reinyectar.
    trozos: list[bytes] = []
    leidos = 0
    async for trozo in request.stream():
        leidos += len(trozo)
        if leidos > maximo:
            return True
        trozos.append(trozo)
    body = b"".join(trozos)

    async def receive() -> dict:
        return {"type": "http.request", "body": body, "more_body": False}

    request._receive = receive  # type: ignore[attr-defined]
    request._body = body  # type: ignore[attr-defined]
    return False


def crear_app() -> FastAPI:
    """Crea y configura la aplicación FastAPI. Usada por uvicorn/tests."""

    configuracion = obtener_configuracion()

    # Logging estructurado JSON en producción, texto en desarrollo.
    formato_log = "json" if not configuracion.habilitar_docs else "text"
    configurar_logging(nivel="INFO", formato=formato_log)

    docs = configuracion.habilitar_docs
    app = FastAPI(
        title="Gestión de Activos API",
        docs_url="/docs" if docs else None,
        redoc_url="/redoc" if docs else None,
        openapi_url="/openapi.json" if docs else None,
    )
    limitador = LimitadorPeticiones(LIMITE_PETICIONES, VENTANA_RATE_LIMIT)

    @app.middleware("http")
    async def seguridad_y_limite(request: Request, call_next):
        """Rate limiting por IP, tamaño del cuerpo y cabeceras de seguridad."""

        request_id = uuid4().hex

        # Propagar contexto de logging: el user_id aún no se conoce aquí,
        # se actualizará dentro de usuario_actual() una vez validado el token.
        set_request_context(request_id=request_id)

        if request.method in {"POST", "PUT", "PATCH"} and await _cuerpo_excede_limite(
            request, TAMANO_MAXIMO_CUERPO
        ):
            return _respuesta_error(
                request,
                status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
                "El cuerpo de la petición es demasiado grande",
                request_id,
            )

        # El endpoint de salud queda exento de rate limiting (monitoreo).
        if request.url.path != RUTA_SALUD and not limitador.permitir(
            _ip_cliente(request, configuracion.confiar_headers_proxy)
        ):
            return _respuesta_error(
                request,
                status.HTTP_429_TOO_MANY_REQUESTS,
                "Demasiadas peticiones. Intenta más tarde.",
                request_id,
            )

        respuesta = await call_next(request)
        _aplicar_cabeceras_seguridad(request, respuesta, request_id)
        return respuesta

    # CORS va al final para quedar como middleware más externo y cubrir los
    # errores tempranos (413/429) con su propia lista de orígenes.
    app.add_middleware(
        CORSMiddleware,
        allow_origins=configuracion.cors_origenes,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    app.add_exception_handler(ErrorDeNegocio, manejar_error_de_negocio)
    app.add_exception_handler(APIError, manejar_error_de_bd)

    @app.get("/salud")
    def salud():
        """Endpoint público de salud. Usado por monitoreo/despliegue."""

        return {"estado": "ok"}

    app.include_router(auth_router)
    app.include_router(usuarios_router)
    app.include_router(tickets_router)
    app.include_router(equipos_router)
    app.include_router(reportes_router)
    return app


app = crear_app()
