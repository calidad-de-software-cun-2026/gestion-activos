# Schemas de reportes. Capa: módulo reportes (RF-11).
from typing import Dict, List, Optional

from pydantic import BaseModel


class EquipoConMasTickets(BaseModel):
    id: str
    codigo: str
    tipo: str
    marca: Optional[str] = None  # en equipos, marca y modelo son opcionales
    modelo: Optional[str] = None
    total: int


class ResumenReporte(BaseModel):
    dias: int
    tickets_por_estado: Dict[str, int]
    equipos_por_estado: Dict[str, int]
    pendientes_por_prioridad: Dict[str, int]
    creados_en_periodo: int
    cerrados_en_periodo: int
    horas_promedio_cierre: Optional[float] = None
    mantenimientos_en_periodo: Dict[str, int]
    equipos_con_mas_tickets: List[EquipoConMasTickets]
