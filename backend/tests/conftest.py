# Configuración compartida de pruebas del backend.
# Capa: tests; define fixtures para pruebas de seguridad.

import os
from unittest.mock import MagicMock

import pytest

# La configuración exige credenciales reales: en tests se inyectan valores ficticios
# ANTES de importar la app para que `crear_app()` pueda instanciarse.
os.environ.setdefault("SUPABASE_URL", "http://localhost:54321")
os.environ.setdefault("SUPABASE_SECRET_KEY", "llave-de-prueba")
# Sin caché de perfiles: cada prueba cambia el perfil que devuelve el mock.
os.environ.setdefault("CACHE_PERFILES_SEGUNDOS", "0")

from fastapi.testclient import TestClient  # noqa: E402

from app.core.config import obtener_configuracion  # noqa: E402
from app.core.supabase import obtener_supabase_admin  # noqa: E402
from app.main import crear_app  # noqa: E402


@pytest.fixture(autouse=True)
def limpiar_cache_configuracion():
    """Limpia el @lru_cache de obtener_configuracion antes de cada prueba.

    Sin esto, si un test cambia os.environ después del primer import, la
    instancia cacheada de Configuracion seguiría teniendo los valores viejos.
    """
    obtener_configuracion.cache_clear()
    yield
    obtener_configuracion.cache_clear()


@pytest.fixture
def supabase_admin_mock():
    """Entrega un mock de cliente Supabase. Usado por pruebas de seguridad."""

    return MagicMock()


@pytest.fixture
def cliente(supabase_admin_mock):
    """Crea TestClient con dependencias sobrescritas. Usado por pruebas API."""

    app = crear_app()
    app.dependency_overrides[obtener_supabase_admin] = lambda: supabase_admin_mock
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
