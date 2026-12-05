# Pruebas del módulo equipos.
# Capa: tests; valida endpoint QR (RF-03) sin red.

import cv2
import numpy as np


def _auth_admin(supabase_admin_mock):
    """Configura perfil admin autenticado. Usado por pruebas de equipos."""

    supabase_admin_mock.auth.get_user.return_value.user.id = "00000000-0000-0000-0000-0000000000a1"
    consulta = supabase_admin_mock.table.return_value.select.return_value.eq.return_value
    consulta.maybe_single.return_value.execute.return_value.data = {
        "id": "00000000-0000-0000-0000-0000000000a1",
        "nombre": "Admin",
        "rol": "admin",
        "activo": True,
    }


def test_qr_devuelve_png_y_contiene_codigo(cliente, supabase_admin_mock):
    """RF-03: GET /equipos/{id}/qr devuelve PNG con QR del código."""

    _auth_admin(supabase_admin_mock)
    # El primer maybe_single fue usado por auth; el siguiente por service de equipo.
    consulta = supabase_admin_mock.table.return_value.select.return_value.eq.return_value
    consulta.maybe_single.return_value.execute.side_effect = [
        MagicMockData(
            {
                "id": "00000000-0000-0000-0000-0000000000a1",
                "nombre": "Admin",
                "rol": "admin",
                "activo": True,
            }
        ),
        MagicMockData(
            {"id": "00000000-0000-0000-0000-0000000000f1", "codigo": "EQ-0001", "tipo": "Portátil"}
        ),
    ]

    resp = cliente.get(
        "/equipos/00000000-0000-0000-0000-0000000000f1/qr", headers={"Authorization": "Bearer ok"}
    )

    assert resp.status_code == 200
    assert resp.headers["content-type"].startswith("image/png")
    assert resp.content.startswith(b"\x89PNG\r\n\x1a\n")

    arr = np.frombuffer(resp.content, dtype=np.uint8)
    img = cv2.imdecode(arr, cv2.IMREAD_COLOR)
    detector = cv2.QRCodeDetector()
    data, _, _ = detector.detectAndDecode(img)
    assert data == "EQ-0001"


def test_qr_equipo_inexistente_devuelve_404(cliente, supabase_admin_mock):
    """RF-03: QR de equipo inexistente responde 404."""

    _auth_admin(supabase_admin_mock)
    consulta = supabase_admin_mock.table.return_value.select.return_value.eq.return_value
    consulta.maybe_single.return_value.execute.side_effect = [
        MagicMockData(
            {
                "id": "00000000-0000-0000-0000-0000000000a1",
                "nombre": "Admin",
                "rol": "admin",
                "activo": True,
            }
        ),
        None,  # supabase-py devuelve None (no .data vacío) cuando no hay filas
    ]

    resp = cliente.get(
        "/equipos/00000000-0000-0000-0000-0000000000ff/qr", headers={"Authorization": "Bearer ok"}
    )

    assert resp.status_code == 404


def test_qr_id_invalido_devuelve_422(cliente, supabase_admin_mock):
    """RF-03: un id que no es UUID se rechaza sin consultar la BD."""

    _auth_admin(supabase_admin_mock)
    resp = cliente.get("/equipos/no-es-uuid/qr", headers={"Authorization": "Bearer ok"})

    assert resp.status_code == 422


class MagicMockData:
    """Helper simple para simular respuesta .data de supabase-py en tests."""

    def __init__(self, data):
        self.data = data
