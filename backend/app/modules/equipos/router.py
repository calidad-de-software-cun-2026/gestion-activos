# Router de equipos.
# Capa: módulo equipos/router; expone endpoint QR (RF-03).

from uuid import UUID

from fastapi import APIRouter, Depends
from fastapi.responses import Response

from app.core.seguridad import requiere_rol
from app.core.supabase import obtener_supabase_admin
from app.modules.equipos import service

router = APIRouter(prefix="/equipos", tags=["equipos"])


@router.get("/{equipo_id}/qr")
def obtener_qr_equipo(
    equipo_id: UUID,
    _admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Devuelve PNG del QR del equipo. Usada por admin web/escritorio (RF-03)."""

    equipo = service.obtener_equipo_o_404(supabase_admin, str(equipo_id))
    png = service.generar_qr_png(equipo["codigo"], equipo.get("tipo", ""))
    return Response(content=png, media_type="image/png")
