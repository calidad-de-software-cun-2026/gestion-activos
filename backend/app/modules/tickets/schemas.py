# Schemas de tickets. Capa: módulo tickets (RF-05/RF-06).
from uuid import UUID

from pydantic import BaseModel


class TicketAsignar(BaseModel):
    tecnico_id: UUID
