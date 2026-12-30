# Router de autenticación.
# Capa: módulo auth; expone endpoints de identidad.

from fastapi import APIRouter, Depends

from app.core.seguridad import usuario_actual
from app.core.supabase import obtener_supabase_admin
from app.modules.auth import service
from app.modules.auth.schemas import CambioContrasena

router = APIRouter(prefix="", tags=["auth"])


@router.get("/yo")
def obtener_yo(perfil=Depends(usuario_actual)):
    """Devuelve el perfil autenticado. Usada por clientes web y app (RF-01)."""

    return {
        "id": perfil["id"],
        "nombre": perfil["nombre"],
        "rol": perfil["rol"],
    }


@router.post("/mi/contrasena")
def cambiar_mi_contrasena(
    datos: CambioContrasena,
    perfil=Depends(usuario_actual),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Cambia la contraseña propia y limpia la marca de primer ingreso."""

    return service.cambiar_contrasena_propia(
        supabase_admin,
        perfil["id"],
        datos.contrasena_nueva,
    )
