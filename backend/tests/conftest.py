# Configuración compartida de pruebas del backend.
# Capa: tests; define fixtures para pruebas de seguridad.

from unittest.mock import MagicMock

import pytest
from fastapi.testclient import TestClient

from app.core.supabase import obtener_supabase_admin
from app.main import crear_app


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
