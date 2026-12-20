# Schemas de autenticación.
# Capa: módulo auth; valida entrada de endpoints de identidad.

from pydantic import BaseModel, Field


class CambioContrasena(BaseModel):
    """Datos para cambiar la contraseña propia."""

    contrasena_nueva: str = Field(min_length=12, max_length=128)
