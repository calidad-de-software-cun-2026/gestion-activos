# Router de reportes. Capa: módulo reportes/router (RF-11).
from fastapi import APIRouter, Depends, Query

from app.core.seguridad import requiere_rol
from app.core.supabase import obtener_supabase_admin
from app.modules.reportes import service
from app.modules.reportes.schemas import ResumenReporte

router = APIRouter(prefix="/reportes", tags=["reportes"])


@router.get("/resumen", response_model=ResumenReporte)
def obtener_resumen(
    dias: int = Query(30, ge=1, le=365),
    _admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Obtiene el resumen estadístico para el dashboard del admin."""
    return service.obtener_resumen(supabase_admin, dias)
