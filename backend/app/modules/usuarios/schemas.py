# Schemas de usuarios.
# Capa: módulo usuarios/schemas; usados por router y validación.

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, EmailStr, Field, field_validator

from app.modules.auth.schemas import _validar_fuerza

RolUsuario = Literal["admin", "tecnico", "empleado"]


class UsuarioCrear(BaseModel):
    """Datos para crear usuario. Usado por POST /usuarios (RF-02)."""

    nombre: str = Field(min_length=1)
    correo: EmailStr
    rol: RolUsuario
    contrasena: str = Field(min_length=12, max_length=128)

    @field_validator('contrasena')
    @classmethod
    def fuerza_suficiente(cls, v: str) -> str:
        """Valida que la contraseña inicial cumpla los requisitos de seguridad."""
        return _validar_fuerza(v)


class UsuarioActualizar(BaseModel):
    """Datos editables de usuario. Usado por PATCH /usuarios/{id} (RF-02)."""

    nombre: str | None = Field(default=None, min_length=1)
    rol: RolUsuario | None = None


class UsuarioRespuesta(BaseModel):
    """Respuesta de usuario. Usada por endpoints de usuarios (RF-02)."""

    id: str
    nombre: str
    correo: str
    rol: RolUsuario
    activo: bool
    creado_en: datetime | None = None
