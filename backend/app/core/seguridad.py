# Dependencias de autenticación y autorización.
# Capa: core/seguridad; usada por routers protegidos.

import logging
from collections.abc import Callable
from hashlib import sha256
from threading import Lock
from time import monotonic

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.config import obtener_configuracion
from app.core.logging_config import set_request_context
from app.core.supabase import obtener_supabase_admin

logger = logging.getLogger(__name__)

# La librería de auth expone este error para tokens inválidos/expirados. Si no está
# disponible (versiones distintas), se cae al análisis de atributos del error.
try:
    from gotrue.errors import AuthApiError
except Exception:  # pragma: no cover - depende de la versión instalada
    AuthApiError = None

# Errores de transporte/red: no son culpa del token, son fallos del proveedor.
try:
    import httpx
except Exception:  # pragma: no cover - httpx siempre viene con supabase
    httpx = None

_ERRORES_DE_RED: tuple[type[BaseException], ...] = (ConnectionError, TimeoutError, OSError)
if httpx is not None:
    _ERRORES_DE_RED = _ERRORES_DE_RED + (httpx.HTTPError,)

esquema_bearer = HTTPBearer(auto_error=False)

# Caché corto de perfiles ya validados: evita dos viajes a Supabase por petición.
# Una desactivación tarda como máximo `cache_perfiles_segundos` en notarse.
_CACHE_MAXIMA = 2000
_cache_perfiles: dict[str, tuple[float, dict]] = {}
_candado_cache = Lock()


def _clave_de_token(token: str) -> str:
    """Devuelve una clave opaca para el token (nunca se guarda el token en claro)."""

    return sha256(token.encode("utf-8")).hexdigest()


def _leer_cache(clave: str) -> dict | None:
    """Devuelve el perfil guardado si sigue vigente."""

    ttl = obtener_configuracion().cache_perfiles_segundos
    if ttl <= 0:
        return None

    with _candado_cache:
        entrada = _cache_perfiles.get(clave)
        if entrada is None:
            return None
        guardado_en, perfil = entrada
        if monotonic() - guardado_en > ttl:
            _cache_perfiles.pop(clave, None)
            return None
        return perfil


def _guardar_cache(clave: str, perfil: dict) -> None:
    """Guarda el perfil validado durante un tiempo corto."""

    if obtener_configuracion().cache_perfiles_segundos <= 0:
        return

    with _candado_cache:
        if len(_cache_perfiles) >= _CACHE_MAXIMA:
            _cache_perfiles.pop(next(iter(_cache_perfiles)))
        _cache_perfiles[clave] = (monotonic(), perfil)


def _es_error_de_auth(exc: Exception) -> bool:
    """Indica si el error corresponde a un token inválido/expirado, si el tipo existe."""

    return AuthApiError is not None and isinstance(exc, AuthApiError)


def _estado_http_de(exc: Exception) -> int | None:
    """Extrae el status HTTP de un error de auth, si lo expone."""

    for atributo in ("status", "status_code", "code"):
        valor = getattr(exc, atributo, None)
        if isinstance(valor, int):
            return valor
        if isinstance(valor, str) and valor.isdigit():
            return int(valor)
    return None


def _es_fallo_de_red(exc: Exception) -> bool:
    """Indica si el error parece de red/upstream (503) y no de token inválido (401)."""

    if _es_error_de_auth(exc):
        estado = _estado_http_de(exc)
        return estado is not None and estado >= 500
    return isinstance(exc, _ERRORES_DE_RED)


def _credenciales_ausentes() -> HTTPException:
    """Respuesta 401 estándar cuando falta el header Authorization."""

    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="No autenticado",
        headers={"WWW-Authenticate": "Bearer"},
    )


def _token_invalido() -> HTTPException:
    """Respuesta 401 estándar para un token que Supabase rechaza."""

    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Token inválido",
        headers={"WWW-Authenticate": "Bearer"},
    )


def usuario_actual(
    credenciales: HTTPAuthorizationCredentials | None = Depends(esquema_bearer),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Valida token y carga perfil activo. Usada por endpoints protegidos."""

    if credenciales is None or not credenciales.credentials:
        raise _credenciales_ausentes()

    token = credenciales.credentials
    clave = _clave_de_token(token)

    perfil_guardado = _leer_cache(clave)
    if perfil_guardado is not None:
        return perfil_guardado

    try:
        respuesta_auth = supabase_admin.auth.get_user(token)
    except Exception as exc:
        if _es_fallo_de_red(exc):
            # El proveedor de auth no respondió: no es un token inválido.
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail="No se pudo validar el token; intenta más tarde",
            ) from exc
        logger.info("Token rechazado por Supabase Auth: %s", type(exc).__name__)
        raise _token_invalido() from exc

    usuario = getattr(respuesta_auth, "user", None)
    if usuario is None:
        raise _token_invalido()

    try:
        respuesta_perfil = (
            supabase_admin.table("perfiles")
            .select("id, nombre, rol, activo")
            .eq("id", usuario.id)
            .maybe_single()
            .execute()
        )
    except Exception as exc:
        # El token ya es válido: si falla la consulta es un problema de la BD, no del usuario.
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="No se pudo consultar el perfil",
        ) from exc

    perfil = getattr(respuesta_perfil, "data", None)
    if not perfil:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Usuario sin perfil",
        )

    if not perfil.get("activo"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Usuario inactivo",
        )

    _guardar_cache(clave, perfil)

    # Propagar user_id al contexto de logging para todos los logs de este request.
    set_request_context(user_id=str(perfil.get("id", "")))

    return perfil


def requiere_rol(*roles_permitidos: str) -> Callable:
    """Restringe acceso por rol. Usada como dependencia en routers."""

    def validador(perfil=Depends(usuario_actual)):
        if perfil.get("rol") not in roles_permitidos:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="No autorizado",
            )
        return perfil

    return validador
