# Cliente Supabase administrativo del backend.
# Capa: core/infraestructura; usado por dependencias de seguridad.

from functools import lru_cache

from supabase import Client, create_client

from app.core.config import obtener_configuracion


@lru_cache
def obtener_supabase_admin() -> Client:
    """Crea el cliente Supabase con llave secreta. Usado solo en backend."""

    configuracion = obtener_configuracion()
    return create_client(
        configuracion.supabase_url,
        configuracion.supabase_secret_key.get_secret_value(),
    )
