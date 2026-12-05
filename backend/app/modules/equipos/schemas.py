# Schemas de equipos.
# Capa: módulo equipos/schemas; usados por router.

from pydantic import BaseModel


class EquipoQrRespuesta(BaseModel):
    """Respuesta informativa de QR. Usada internamente; endpoint retorna PNG (RF-03)."""

    codigo: str
