# Servicio de reportes. Capa: módulo reportes (RF-11).
from app.core.errores import ErrorDeNegocio


def obtener_resumen(supabase_admin, dias: int):
    """Obtiene el resumen del dashboard ejecutando la función RPC de la BD (RF-11)."""
    res = supabase_admin.rpc("reporte_resumen", {"p_dias": dias}).execute()
    if res.data is None:
        raise ErrorDeNegocio("No se pudo obtener el resumen", 503)
    return res.data
