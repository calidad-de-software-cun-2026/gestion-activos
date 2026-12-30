# Lógica de autenticación.
# Capa: módulo auth/service; usada por router de auth.

import logging

from app.core.errores import ErrorDeNegocio

logger = logging.getLogger(__name__)


def cambiar_contrasena_propia(supabase_admin, usuario_id: str, contrasena_nueva: str) -> dict:
    """Cambia la contraseña en Auth y limpia la marca de primer ingreso.

    No es atómica entre Auth y Postgres (sistemas distintos). Estrategia segura:
    1) actualiza contraseña en Auth, 2) limpia la marca en perfiles; si falla (2),
    reintenta y usa fallback directo. Si igual falla, devuelve error explícito
    (la contraseña ya cambió y el usuario puede reintentar para sincronizar la marca).
    """

    try:
        supabase_admin.auth.admin.update_user_by_id(
            usuario_id,
            {"password": contrasena_nueva},
        )
    except Exception as exc:
        logger.exception("No se pudo cambiar la contraseña en Auth: %s", usuario_id)
        raise ErrorDeNegocio("No se pudo cambiar la contraseña", 503) from exc

    ultimo_error: Exception | None = None
    for _ in range(2):
        try:
            supabase_admin.rpc(
                "marcar_contrasena_cambiada", {"p_usuario_id": usuario_id}
            ).execute()
            return {"ok": True}
        except Exception as exc:
            ultimo_error = exc
            # Fallback directo por si la migración 0021 aún no está aplicada.
            try:
                res = (
                    supabase_admin.table("perfiles")
                    .update({"debe_cambiar_contrasena": False})
                    .eq("id", usuario_id)
                    .execute()
                )
                if res.data is not None:
                    return {"ok": True}
            except Exception as exc_fallback:
                ultimo_error = exc_fallback

    logger.exception(
        "Contraseña cambiada en Auth pero no se pudo limpiar la marca: %s", usuario_id
    )
    raise ErrorDeNegocio(
        "La contraseña se actualizó, pero no se pudo confirmar el cambio. "
        "Inicia sesión e inténtalo de nuevo.",
        503,
    ) from ultimo_error
