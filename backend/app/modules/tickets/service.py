# Servicio de tickets. Capa: módulo tickets (RF-06).
import logging

from app.core.errores import ErrorDeNegocio, datos_de

logger = logging.getLogger(__name__)

# Estados sobre los que todavía se puede escribir/actualizar un ticket.
ESTADOS_EDITABLES = ["abierto", "asignado", "en_proceso"]
# Máximo de tickets activos (asignado + en_proceso) que un técnico puede tener.
MAX_TICKETS_ACTIVOS = 4
# Horas máximas que un ticket puede quedar en proceso antes de volver a la cola.
HORAS_VENCIMIENTO_TICKET = 4


def _contar_activos_tecnico(supabase_admin, tecnico_id: str) -> int:
    """Cuenta tickets activos (asignado o en_proceso) de un técnico."""
    res = (
        supabase_admin.table("tickets")
        .select("id", count="exact", head=True)
        .eq("tecnico_id", tecnico_id)
        .in_("estado", ["asignado", "en_proceso"])
        .execute()
    )
    return int(res.count or 0)


def asignar_ticket(supabase_admin, ticket_id: str, tecnico_id: str, admin_id: str):
    """Asigna/reasigna un ticket a un técnico activo (RF-06)."""
    res_ticket = (
        supabase_admin.table("tickets")
        .select("id, estado, tecnico_id")
        .eq("id", ticket_id)
        .execute()
    )
    if not res_ticket.data:
        raise ErrorDeNegocio("El ticket no existe", 404)
    ticket = res_ticket.data[0]

    if ticket["estado"] in ["resuelto", "cerrado"]:
        raise ErrorDeNegocio("No se puede asignar un ticket resuelto o cerrado", 409)

    if ticket["tecnico_id"] == tecnico_id:
        raise ErrorDeNegocio("El ticket ya está asignado a ese técnico", 409)

    res_tec = (
        supabase_admin.table("perfiles")
        .select("id, rol, activo")
        .eq("id", tecnico_id)
        .maybe_single()
        .execute()
    )
    tec = datos_de(res_tec)
    if not tec or tec["rol"] != "tecnico" or not tec["activo"]:
        raise ErrorDeNegocio("El usuario no es un técnico activo", 409)

    activos = _contar_activos_tecnico(supabase_admin, tecnico_id)
    if activos >= MAX_TICKETS_ACTIVOS:
        raise ErrorDeNegocio(
            f"El técnico ya tiene {MAX_TICKETS_ACTIVOS} tickets activos (máximo permitido)",
            409,
        )

    # Update condicional: si entre el select y este update el ticket se cerró o
    # modificó, no se devuelve fila y se informa el conflicto (evita TOCTOU).
    # La capacidad también se valida en BD (trigger 0020) para cubrir carreras.
    try:
        res_up = (
            supabase_admin.table("tickets")
            .update(
                {"tecnico_id": tecnico_id, "estado": "asignado", "actualizado_por": admin_id}
            )
            .eq("id", ticket_id)
            .in_("estado", ESTADOS_EDITABLES)
            .select()
            .execute()
        )
    except Exception as exc:
        mensaje = str(getattr(exc, "message", "") or exc).lower()
        if "tickets activos" in mensaje and "máximo" in mensaje:
            raise ErrorDeNegocio(
                f"El técnico ya tiene {MAX_TICKETS_ACTIVOS} tickets activos (máximo permitido)",
                409,
            ) from exc
        raise

    if not res_up.data:
        raise ErrorDeNegocio("El ticket ya fue cerrado o modificado", 409)
    return res_up.data[0]


def listar_carga_tecnicos(supabase_admin):
    """Lista técnicos activos con su carga de tickets activos (asignado o en_proceso)."""
    res_tec = (
        supabase_admin.table("perfiles")
        .select("id, nombre")
        .eq("rol", "tecnico")
        .eq("activo", True)
        .order("nombre")
        .execute()
    )
    tecnicos = res_tec.data or []

    res_t = (
        supabase_admin.table("tickets")
        .select("tecnico_id")
        .in_("estado", ["asignado", "en_proceso"])
        .execute()
    )
    tickets = res_t.data or []

    carga = {}
    for t in tickets:
        tid = t.get("tecnico_id")
        if tid:
            carga[tid] = carga.get(tid, 0) + 1

    resultado = []
    for tec in tecnicos:
        tid = tec["id"]
        activos = carga.get(tid, 0)
        resultado.append(
            {
                "id": tid,
                "nombre": tec["nombre"],
                "activos": activos,
                "disponible": activos < MAX_TICKETS_ACTIVOS,
            }
        )

    resultado.sort(key=lambda x: (x["activos"], str(x.get("nombre", "")).lower()))
    return resultado


def elegir_tecnico(cargas: list[dict]) -> dict | None:
    """Regla RF-12: el técnico activo con menos tickets activos;

    si empatan, el primero por nombre. Solo considera técnicos con capacidad.
    """
    disponibles = [c for c in cargas if c.get("disponible", True)]
    if not disponibles:
        return None
    cargas_ordenadas = sorted(
        disponibles,
        key=lambda x: (x.get("activos", 0), str(x.get("nombre", "")).lower()),
    )
    return cargas_ordenadas[0]


def devolver_tickets_vencidos(supabase_admin, horas: int = HORAS_VENCIMIENTO_TICKET) -> int:
    """Devuelve a la cola los tickets en proceso que superaron el plazo."""
    try:
        res = supabase_admin.rpc("devolver_tickets_vencidos", {"p_horas": horas}).execute()
    except Exception:
        # Si la migración aún no se aplicó, no rompemos la consulta.
        logger.warning("No se pudo ejecutar devolver_tickets_vencidos", exc_info=True)
        return 0
    dato = res.data
    if isinstance(dato, int):
        return dato
    if isinstance(dato, list) and dato:
        primero = dato[0]
        if isinstance(primero, dict):
            return int(primero.get("devolver_tickets_vencidos", 0) or 0)
        if isinstance(primero, int):
            return primero
    return 0


def asignar_automatico(supabase_admin, ticket_id: str, admin_id: str):
    """Asigna automáticamente un ticket abierto sin técnico

    al técnico con menos carga (RF-12).
    """
    devolver_tickets_vencidos(supabase_admin)

    res_ticket = (
        supabase_admin.table("tickets")
        .select("id, estado, tecnico_id")
        .eq("id", ticket_id)
        .execute()
    )
    if not res_ticket.data:
        raise ErrorDeNegocio("El ticket no existe", 404)
    ticket = res_ticket.data[0]

    if ticket.get("tecnico_id") is not None:
        raise ErrorDeNegocio("El ticket ya tiene técnico. Usa Reasignar.", 409)

    if ticket.get("estado") != "abierto":
        raise ErrorDeNegocio("El ticket no está abierto", 409)

    cargas = listar_carga_tecnicos(supabase_admin)
    tecnico = elegir_tecnico(cargas)
    if not tecnico:
        raise ErrorDeNegocio("No hay técnicos con capacidad disponible", 409)

    asignado = asignar_ticket(supabase_admin, ticket_id, tecnico["id"], admin_id)

    # Re-chequeo best-effort: confirma que la fila quedó efectivamente asignada.
    estado_final = asignado.get("estado") if isinstance(asignado, dict) else None
    if estado_final is not None and estado_final != "asignado":
        raise ErrorDeNegocio("El ticket ya fue cerrado o modificado", 409)

    return {
        "ticket_id": ticket_id,
        "tecnico_id": tecnico["id"],
        "tecnico_nombre": tecnico["nombre"],
    }
