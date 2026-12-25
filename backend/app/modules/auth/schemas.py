# Schemas de autenticación.
# Capa: módulo auth; valida entrada de endpoints de identidad.

import re

from pydantic import BaseModel, Field, field_validator

# Expresiones regulares para los requisitos de fuerza de contraseña.
# Deben coincidir con los que usa el frontend (IndicadorContrasena).
_RE_MAYUSCULA = re.compile(r'[A-Z]')
_RE_MINUSCULA = re.compile(r'[a-z]')
_RE_NUMERO = re.compile(r'[0-9]')
_RE_ESPECIAL = re.compile(r'[^A-Za-z0-9]')


def _validar_fuerza(contrasena: str) -> str:
    """Valida que la contraseña cumpla todos los requisitos de seguridad."""

    errores: list[str] = []
    if len(contrasena) < 12:
        errores.append('al menos 12 caracteres')
    if not _RE_MAYUSCULA.search(contrasena):
        errores.append('al menos una mayúscula')
    if not _RE_MINUSCULA.search(contrasena):
        errores.append('al menos una minúscula')
    if not _RE_NUMERO.search(contrasena):
        errores.append('al menos un número')
    if not _RE_ESPECIAL.search(contrasena):
        errores.append('al menos un carácter especial')

    if errores:
        raise ValueError(
            'La contraseña debe tener: ' + ', '.join(errores) + '.'
        )
    return contrasena


class CambioContrasena(BaseModel):
    """Datos para cambiar la contraseña propia."""

    contrasena_nueva: str = Field(min_length=12, max_length=128)

    @field_validator('contrasena_nueva')
    @classmethod
    def fuerza_suficiente(cls, v: str) -> str:
        """Valida que la nueva contraseña cumpla los requisitos de seguridad."""
        return _validar_fuerza(v)
