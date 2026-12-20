# Router de tickets. Capa: módulo tickets/router (RF-05/RF-06).
from uuid import UUID

from fastapi import APIRouter, Depends

from app.core.seguridad import requiere_rol
from app.core.supabase import obtener_supabase_admin
from app.modules.tickets import service
from app.modules.tickets.schemas import TicketAsignar

router = APIRouter(prefix="/tickets", tags=["tickets"])


@router.post("/{ticket_id}/asignar")
def asignar_ticket(
    ticket_id: UUID,
    datos: TicketAsignar,
    admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Asigna o reasigna un ticket a un técnico."""
    return service.asignar_ticket(
        supabase_admin, str(ticket_id), str(datos.tecnico_id), admin["id"]
    )


@router.post("/{ticket_id}/asignar-auto")
def asignar_automatico(
    ticket_id: UUID,
    admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Asigna automáticamente un ticket abierto sin técnico (RF-12)."""
    return service.asignar_automatico(supabase_admin, str(ticket_id), admin["id"])


@router.get("/carga-tecnicos")
def listar_carga_tecnicos(
    _admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Devuelve la carga de tickets activos por técnico."""
    # Lazy: antes de mostrar la carga, devolvemos a la cola los tickets vencidos.
    service.devolver_tickets_vencidos(supabase_admin)
    return service.listar_carga_tecnicos(supabase_admin)


@router.post("/devolver-vencidos")
def devolver_vencidos(
    _admin=Depends(requiere_rol("admin")),
    supabase_admin=Depends(obtener_supabase_admin),
):
    """Devuelve a la cola los tickets en proceso vencidos (lazy, solo admin)."""
    cantidad = service.devolver_tickets_vencidos(supabase_admin)
    return {"devueltos": cantidad}
