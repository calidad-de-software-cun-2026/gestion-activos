# Configuración de la aplicación backend.
# Capa: core/configuración; usada por main, supabase y seguridad.

from pydantic_settings import BaseSettings, SettingsConfigDict


class Configuracion(BaseSettings):
    """Carga variables de entorno del backend."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    supabase_url: str = ""
    supabase_secret_key: str = ""
    cors_origenes: list[str] = ["http://localhost:5173"]


def obtener_configuracion() -> Configuracion:
    """Devuelve la configuración de la app. Usada por dependencias y arranque."""

    return Configuracion()
