# Lógica de negocio de usuarios.
# Capa: módulo usuarios/service; usada por router de usuarios (RF-02).

import logging
import secrets
import string

from app.core.errores import ErrorDeNegocio, datos_de

logger = logging.getLogger(__name__)

# Tope de páginas al recorrer Auth: evita un bucle sin salida si la API repite datos.
MAX_PAGINAS_AUTH = 100


def _extraer_auth(usuario_auth) -> tuple[str, str]:
    """Extrae id y correo de objeto usuario de Supabase. Uso interno del servicio."""

    if isinstance(usuario_auth, dict):
        return usuario_auth.get("id") or "", usuario_auth.get("email") or ""
    return getattr(usuario_auth, "id", "") or "", getattr(usuario_auth, "email", "") or ""


def _lista_de_usuarios(respuesta) -> list:
    """Normaliza la respuesta de auth.admin.list_users (.users o lista directa)."""

    if respuesta is None:
        return []
    usuarios = getattr(respuesta, "users", None)
    if usuarios is not None:
        return list(usuarios)
    if isinstance(respuesta, list):
        return respuesta
    return list(respuesta)


def listar_usuarios(supabase_admin):
    """Lista usuarios combinando perfiles y auth. Usada por GET /usuarios (RF-02)."""

    perfiles_resp = (
        supabase_admin.table("perfiles").select("id,nombre,rol,activo,creado_en").execute()
    )
    perfiles = perfiles_resp.data or []

    # auth.admin.list_users() pagina de a 50 por defecto; se recorre hasta agotar.
    usuarios_lista = []
    por_pagina = 200
    for pagina in range(1, MAX_PAGINAS_AUTH + 1):
        lote = _lista_de_usuarios(
            supabase_admin.auth.admin.list_users(page=pagina, per_page=por_pagina)
        )
        usuarios_lista.extend(lote)
        if len(lote) < por_pagina:
            break
    else:
        logger.warning(
            "Se alcanzó el tope de %s páginas al listar usuarios de Auth",
            MAX_PAGINAS_AUTH,
        )

    # Mapeo de id a correo para combinación eficiente.
    correos = {}
    for u in usuarios_lista:
        uid, uemail = _extraer_auth(u)
        if uid:
            correos[uid] = uemail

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
        codigo = str(getattr(exc, "code", "") or "").lower()
        mensaje = str(getattr(exc, "message", "") or exc).lower()
        if (
            "already" in mensaje
            or "exists" in mensaje
            or "duplicate" in mensaje
            or "already" in codigo
            or "exists" in codigo
            or "duplicate" in codigo
        ):
            raise ErrorDeNegocio("El correo ya existe", 409) from exc
        logger.exception("No se pudo crear el usuario en Auth")
        raise

    usuario_auth = getattr(creado, "user", creado)
    usuario_id, _ = _extraer_auth(usuario_auth)
    if not usuario_id:
        # Sin id no se puede crear el perfil ni limpiar Auth: error de upstream.
        raise ErrorDeNegocio("No se pudo obtener el identificador del usuario", 503)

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
        try:
            supabase_admin.auth.admin.delete_user(usuario_id)
        except Exception:
            logger.exception(
                "No se pudo borrar el usuario huérfano en Auth: %s", usuario_id
            )
        raise ErrorDeNegocio("No se pudo crear el perfil del usuario", 400) from exc

    perfil = (perfil_resp.data or [{}])[0]
    logger.info(
        "Usuario creado",
        extra={"accion": "usuario_creado", "nuevo_usuario_id": usuario_id, "rol": datos.rol},
    )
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
        _, correo = _extraer_auth(u)
    except Exception:
        logger.exception("No se pudo obtener el correo del usuario: %s", usuario_id)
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

    if not usuario_id:
        raise ErrorDeNegocio("Usuario inválido", 400)
    if usuario_id == actor_id:
        raise ErrorDeNegocio("No puedes desactivarte a ti mismo", 409)
    perfil = _obtener_perfil_o_404(supabase_admin, usuario_id)
    _validar_restricciones_rol(supabase_admin, perfil, perfil["rol"], desactivando=True)

    try:
        supabase_admin.auth.admin.update_user_by_id(usuario_id, {"ban_duration": "876000h"})
    except Exception as exc:
        raise ErrorDeNegocio(
            "No se pudo bloquear el acceso del usuario; intenta de nuevo", 503
        ) from exc

    try:
        supabase_admin.table("perfiles").update({"activo": False}).eq("id", usuario_id).execute()
    except Exception as exc:
        # Sin cambio en el perfil la desactivación queda a medias: se revierte el bloqueo.
        try:
            supabase_admin.auth.admin.update_user_by_id(usuario_id, {"ban_duration": "none"})
        except Exception:
            logger.exception(
                "No se pudo revertir el bloqueo en Auth tras fallar el perfil: %s", usuario_id
            )
        raise ErrorDeNegocio(
            "No se pudo desactivar el perfil del usuario; intenta de nuevo", 503
        ) from exc
    logger.warning(
        "Usuario desactivado",
        extra={"accion": "usuario_desactivado", "usuario_afectado_id": usuario_id},
    )
    return {"ok": True}


def activar_usuario(supabase_admin, usuario_id: str):
    """Activa usuario y quita bloqueo en Auth. Usada por POST /activar (RF-02)."""

    if not usuario_id:
        raise ErrorDeNegocio("Usuario inválido", 400)
    _obtener_perfil_o_404(supabase_admin, usuario_id)
    supabase_admin.table("perfiles").update({"activo": True}).eq("id", usuario_id).execute()
    try:
        supabase_admin.auth.admin.update_user_by_id(usuario_id, {"ban_duration": "none"})
    except Exception as exc:
        # Sin desbloqueo en Auth la activación queda a medias: se revierte el perfil.
        try:
            supabase_admin.table("perfiles").update({"activo": False}).eq(
                "id", usuario_id
            ).execute()
        except Exception:
            logger.exception(
                "No se pudo revertir el perfil tras fallar la activación: %s", usuario_id
            )
        raise ErrorDeNegocio(
            "No se pudo habilitar el acceso del usuario; intenta de nuevo", 503
        ) from exc
    logger.info(
        "Usuario activado",
        extra={"accion": "usuario_activado", "usuario_afectado_id": usuario_id},
    )
    return {"ok": True}


def _generar_contrasena_temporal() -> str:
    """Genera contraseña temporal segura de 16 caracteres con todos los requisitos de fuerza."""

    # Garantiza al menos un carácter de cada clase requerida.
    obligatorios = [
        secrets.choice(string.ascii_uppercase),
        secrets.choice(string.ascii_lowercase),
        secrets.choice(string.digits),
        secrets.choice("!@#$%^&*"),
    ]
    alfabeto = string.ascii_letters + string.digits + "!@#$%^&*"
    relleno = [secrets.choice(alfabeto) for _ in range(12)]
    chars = obligatorios + relleno
    secrets.SystemRandom().shuffle(chars)
    return "".join(chars)


def restablecer_contrasena(supabase_admin, usuario_id: str, actor_id: str) -> dict:
    """Genera contraseña temporal, la aplica en Auth y activa debe_cambiar_contrasena."""

    if not usuario_id:
        raise ErrorDeNegocio("Usuario inválido", 400)
    if usuario_id == actor_id:
        raise ErrorDeNegocio("No puedes restablecer tu propia contraseña", 409)

    perfil = _obtener_perfil_o_404(supabase_admin, usuario_id)
    if not perfil.get("activo"):
        raise ErrorDeNegocio("No se puede restablecer la contraseña de un usuario inactivo", 409)

    nueva = _generar_contrasena_temporal()

    try:
        supabase_admin.auth.admin.update_user_by_id(usuario_id, {"password": nueva})
    except Exception as exc:
        raise ErrorDeNegocio(
            "No se pudo actualizar la contraseña; intenta de nuevo", 503
        ) from exc

    supabase_admin.table("perfiles").update({"debe_cambiar_contrasena": True}).eq(
        "id", usuario_id
    ).execute()

    logger.warning(
        "Contraseña restablecida",
        extra={"accion": "contrasena_restablecida", "usuario_afectado_id": usuario_id},
    )
    return {"contrasena_temporal": nueva}
