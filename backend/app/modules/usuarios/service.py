# Lógica de negocio de usuarios.
# Capa: módulo usuarios/service; usada por router de usuarios (RF-02).

from app.core.errores import ErrorDeNegocio, datos_de


def _obtener_correo(usuario_auth) -> str:
    """Extrae correo de objeto usuario de Supabase. Uso interno del servicio."""

    if isinstance(usuario_auth, dict):
        return usuario_auth.get("email") or ""
    return getattr(usuario_auth, "email", "") or ""


def _obtener_id(usuario_auth) -> str:
    """Extrae id de objeto usuario de Supabase. Uso interno del servicio."""

    if isinstance(usuario_auth, dict):
        return usuario_auth.get("id") or ""
    return getattr(usuario_auth, "id", "") or ""


def listar_usuarios(supabase_admin):
    """Lista usuarios combinando perfiles y auth. Usada por GET /usuarios (RF-02)."""

    perfiles_resp = (
        supabase_admin.table("perfiles").select("id,nombre,rol,activo,creado_en").execute()
    )
    perfiles = perfiles_resp.data or []
    usuarios_auth = supabase_admin.auth.admin.list_users()
    usuarios_lista = getattr(usuarios_auth, "users", usuarios_auth) or []
    correos = {_obtener_id(u): _obtener_correo(u) for u in usuarios_lista}

    resultado = []
    for perfil in perfiles:
        resultado.append(
            {
                "id": perfil["id"],
                "nombre": perfil["nombre"],
                "correo": correos.get(perfil["id"], ""),
                "rol": perfil["rol"],
                "activo": perfil["activo"],
                "creado_en": perfil.get("creado_en"),
            }
        )
    resultado.sort(key=lambda u: (u["nombre"] or "").lower())
    return resultado


def crear_usuario(supabase_admin, datos):
    """Crea usuario en Auth y perfil. Usada por POST /usuarios (RF-02)."""

    try:
        creado = supabase_admin.auth.admin.create_user(
            {
                "email": datos.correo,
                "password": datos.contrasena,
                "email_confirm": True,
            }
        )
    except Exception as exc:
        mensaje = str(exc).lower()
        if "already" in mensaje or "exists" in mensaje or "duplicate" in mensaje:
            raise ErrorDeNegocio("El correo ya existe", 409) from exc
        raise

    usuario_auth = getattr(creado, "user", creado)
    usuario_id = _obtener_id(usuario_auth)
    try:
        perfil_resp = (
            supabase_admin.table("perfiles")
            .insert(
                {
                    "id": usuario_id,
                    "nombre": datos.nombre,
                    "rol": datos.rol,
                    "activo": True,
                }
            )
            .execute()
        )
    except Exception as exc:
        # Regla RF-02: no dejar usuarios huérfanos en Auth si falla perfil.
        supabase_admin.auth.admin.delete_user(usuario_id)
        raise ErrorDeNegocio("No se pudo crear el perfil del usuario", 400) from exc

    perfil = (perfil_resp.data or [{}])[0]
    return {
        "id": usuario_id,
        "nombre": perfil.get("nombre", datos.nombre),
        "correo": datos.correo,
        "rol": perfil.get("rol", datos.rol),
        "activo": perfil.get("activo", True),
        "creado_en": perfil.get("creado_en"),
    }


def _obtener_perfil_o_404(supabase_admin, usuario_id: str):
    """Obtiene perfil o lanza 404. Uso interno del servicio."""

    resp = (
        supabase_admin.table("perfiles")
        .select("id,nombre,rol,activo,creado_en")
        .eq("id", usuario_id)
        .maybe_single()
        .execute()
    )
    perfil = datos_de(resp)
    if not perfil:
        raise ErrorDeNegocio("Usuario no encontrado", 404)
    return perfil


def _validar_restricciones_rol(
    supabase_admin, perfil, nuevo_rol: str | None, *, desactivando: bool = False
):
    """Valida restricciones de cambio/desactivación por rol. Uso interno (RF-02)."""

    rol_actual = perfil["rol"]
    rol_destino = nuevo_rol or rol_actual
    if rol_actual == "tecnico" and (desactivando or rol_destino != "tecnico"):
        tickets = (
            supabase_admin.table("tickets")
            .select("id")
            .eq("tecnico_id", perfil["id"])
            .in_("estado", ["asignado", "en_proceso"])
            .limit(1)
            .execute()
        )
        if tickets.data:
            raise ErrorDeNegocio(
                "El técnico tiene tickets asignados o en proceso; reasigna sus tickets primero",
                409,
            )
    if rol_actual == "empleado" and (desactivando or rol_destino != "empleado"):
        equipos = (
            supabase_admin.table("equipos")
            .select("id")
            .eq("asignado_a", perfil["id"])
            .limit(1)
            .execute()
        )
        if equipos.data:
            raise ErrorDeNegocio(
                "El empleado tiene equipos asignados; devuelve sus equipos primero",
                409,
            )


def actualizar_usuario(supabase_admin, usuario_id: str, datos, actor_id: str):
    """Actualiza nombre/rol de usuario. Usada por PATCH /usuarios/{id} (RF-02)."""

    perfil = _obtener_perfil_o_404(supabase_admin, usuario_id)
    if datos.rol and usuario_id == actor_id:
        raise ErrorDeNegocio("No puedes cambiar tu propio rol", 409)

    _validar_restricciones_rol(supabase_admin, perfil, datos.rol)

    cambios = {}
    if datos.nombre is not None:
        cambios["nombre"] = datos.nombre
    if datos.rol is not None:
        cambios["rol"] = datos.rol
    if not cambios:
        cambios["nombre"] = perfil["nombre"]

    actualizado = supabase_admin.table("perfiles").update(cambios).eq("id", usuario_id).execute()
    perfil_actualizado = (actualizado.data or [perfil])[0]
    correo = ""
    try:
        usuario_auth = supabase_admin.auth.admin.get_user_by_id(usuario_id)
        u = getattr(usuario_auth, "user", usuario_auth)
        correo = _obtener_correo(u)
    except Exception:
        correo = ""
    return {
        "id": usuario_id,
        "nombre": perfil_actualizado.get("nombre", perfil["nombre"]),
        "correo": correo,
        "rol": perfil_actualizado.get("rol", perfil["rol"]),
        "activo": perfil_actualizado.get("activo", perfil["activo"]),
        "creado_en": perfil_actualizado.get("creado_en", perfil.get("creado_en")),
    }


def desactivar_usuario(supabase_admin, usuario_id: str, actor_id: str):
    """Desactiva usuario y lo bloquea en Auth. Usada por POST /desactivar (RF-02)."""

    if usuario_id == actor_id:
        raise ErrorDeNegocio("No puedes desactivarte a ti mismo", 409)
    perfil = _obtener_perfil_o_404(supabase_admin, usuario_id)
    _validar_restricciones_rol(supabase_admin, perfil, perfil["rol"], desactivando=True)

    supabase_admin.table("perfiles").update({"activo": False}).eq("id", usuario_id).execute()
    try:
        supabase_admin.auth.admin.update_user_by_id(usuario_id, {"ban_duration": "876000h"})
    except Exception as exc:
        # Sin bloqueo en Auth la desactivación queda a medias: se revierte el perfil.
        supabase_admin.table("perfiles").update({"activo": True}).eq("id", usuario_id).execute()
        raise ErrorDeNegocio(
            "No se pudo bloquear el acceso del usuario; intenta de nuevo", 503
        ) from exc
    return {"ok": True}


def activar_usuario(supabase_admin, usuario_id: str):
    """Activa usuario y quita bloqueo en Auth. Usada por POST /activar (RF-02)."""

    _obtener_perfil_o_404(supabase_admin, usuario_id)
    supabase_admin.table("perfiles").update({"activo": True}).eq("id", usuario_id).execute()
    supabase_admin.auth.admin.update_user_by_id(usuario_id, {"ban_duration": "none"})
    return {"ok": True}
