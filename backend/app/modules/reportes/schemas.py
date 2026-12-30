# Schemas de reportes. Capa: módulo reportes (RF-11).

from pydantic import BaseModel


class EquipoConMasTickets(BaseModel):
    id: str
    codigo: str
    tipo: str
    marca: str | None = None  # en equipos, marca y modelo son opcionales
    modelo: str | None = None
    total: int


class ResumenReporte(BaseModel):
    dias: int
    tickets_por_estado: dict[str, int]
    equipos_por_estado: dict[str, int]
    pendientes_por_prioridad: dict[str, int]
    creados_en_periodo: int
    cerrados_en_periodo: int
    horas_promedio_cierre: float | None = None
    mantenimientos_en_periodo: dict[str, int]
    equipos_con_mas_tickets: list[EquipoConMasTickets]
