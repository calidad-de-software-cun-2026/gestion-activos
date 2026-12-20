# Configuración de la aplicación backend.
# Capa: core/configuración; usada por main, supabase y seguridad.

from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Configuracion(BaseSettings):
    """Carga variables de entorno del backend."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    # Sin valores por defecto: la app no debe arrancar sin credenciales de Supabase.
    supabase_url: str
    supabase_secret_key: SecretStr
    cors_origenes: list[str] = ["http://localhost:5173"]
    # /docs y /openapi.json solo se publican cuando se piden explícitamente.
    habilitar_docs: bool = False
    # Segundos que se guarda un perfil ya validado (0 desactiva la caché).
    cache_perfiles_segundos: float = 30.0
    # Confiar headers de proxy (X-Forwarded-For/Real-IP) solo detrás de proxy conocido.
    confiar_headers_proxy: bool = False


def obtener_configuracion() -> Configuracion:
    """Devuelve la configuración de la app. Usada por dependencias y arranque."""

    return Configuracion()
