# Router de usuarios.
# Capa: módulo usuarios/router; expone endpoints admin (RF-02).

from uuid import UUID

from fastapi import APIRouter, Depends

from app.core.seguridad import requiere_rol
from app.core.supabase import obtener_supabase_admin
from app.modules.usuarios import service
from app.modules.usuarios.schemas import UsuarioActualizar, UsuarioCrear, UsuarioRespuesta

router = APIRouter(prefix="/usuarios", tags=["usuarios"])


@router.get("", response_model=list[UsuarioRespuesta])
def listar_usuarios(
    _admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Lista usuarios. Usada por panel admin (RF-02)."""

    return service.listar_usuarios(supabase_admin)


@router.post("", response_model=UsuarioRespuesta)
def crear_usuario(
    datos: UsuarioCrear,
    _admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Crea usuario. Usada por panel admin (RF-02)."""

    return service.crear_usuario(supabase_admin, datos)


@router.patch("/{usuario_id}", response_model=UsuarioRespuesta)
def actualizar_usuario(
    usuario_id: UUID,
    datos: UsuarioActualizar,
    admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Actualiza usuario. Usada por panel admin (RF-02)."""

    return service.actualizar_usuario(supabase_admin, str(usuario_id), datos, admin["id"])


@router.post("/{usuario_id}/desactivar")
def desactivar_usuario(
    usuario_id: UUID,
    admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Desactiva usuario. Usada por panel admin (RF-02)."""

    return service.desactivar_usuario(supabase_admin, str(usuario_id), admin["id"])


@router.post("/{usuario_id}/activar")
def activar_usuario(
    usuario_id: UUID,
    _admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Activa usuario. Usada por panel admin (RF-02)."""

    return service.activar_usuario(supabase_admin, str(usuario_id))


@router.post("/{usuario_id}/restablecer-contrasena")
def restablecer_contrasena_usuario(
    usuario_id: UUID,
    admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Restablece contraseña temporal de usuario. Usada por panel admin (RF-02)."""

    return service.restablecer_contrasena(supabase_admin, str(usuario_id), admin["id"])
