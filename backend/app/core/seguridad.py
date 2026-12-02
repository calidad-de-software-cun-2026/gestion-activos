# Dependencias de autenticación y autorización.
# Capa: core/seguridad; usada por routers protegidos.

from typing import Callable

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.supabase import obtener_supabase_admin

esquema_bearer = HTTPBearer(auto_error=True)


def usuario_actual(
    credenciales: HTTPAuthorizationCredentials = Depends(esquema_bearer),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Valida token y carga perfil activo. Usada por endpoints protegidos."""

    token = credenciales.credentials

    try:
        respuesta_auth = supabase_admin.auth.get_user(token)
    except Exception as exc:
        # Cualquier fallo al validar el token se trata como token inválido.
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido",
        ) from exc

    usuario = getattr(respuesta_auth, "user", None)
    if usuario is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token inválido",
        )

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
