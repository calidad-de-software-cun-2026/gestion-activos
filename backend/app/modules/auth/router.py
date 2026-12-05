# Router de autenticación.
# Capa: módulo auth; expone endpoints de identidad.

from fastapi import APIRouter, Depends

from app.core.seguridad import usuario_actual

router = APIRouter(prefix="", tags=["auth"])


@router.get("/yo")
def obtener_yo(perfil=Depends(usuario_actual)):
    """Devuelve el perfil autenticado. Usada por clientes web y app (RF-01)."""

    return {
        "id": perfil["id"],
        "nombre": perfil["nombre"],
        "rol": perfil["rol"],
    }
