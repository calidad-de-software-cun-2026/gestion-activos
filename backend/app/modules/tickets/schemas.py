# Schemas de tickets. Capa: módulo tickets (RF-05/RF-06).
from pydantic import UUID4, BaseModel


class TicketAsignar(BaseModel):
    tecnico_id: UUID4
