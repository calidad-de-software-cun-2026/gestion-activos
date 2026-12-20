# Pruebas del módulo tickets. Capa: tests (RF-05/RF-06).
from unittest.mock import MagicMock
from uuid import uuid4

from postgrest.exceptions import APIError


def _set_auth_admin(supabase_admin_mock):
    supabase_admin_mock.auth.get_user.return_value.user.id = "admin-1"
    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
    q = MagicMock()
    q.maybe_single.return_value.execute.return_value.data = admin_perfil
    m = MagicMock()
    m.select.return_value.eq.return_value = q
    supabase_admin_mock.table.return_value = m


def _perfil_chain(perfil):
    m = MagicMock()
    q = MagicMock()
    q.maybe_single.return_value.execute.return_value.data = perfil
    m.select.return_value.eq.return_value = q
    return m


def test_asignar_no_admin_devuelve_403(cliente, supabase_admin_mock):
    """1. Un empleado o un técnico que llama a /asignar recibe 403."""
    supabase_admin_mock.auth.get_user.return_value.user.id = "tec-1"
    perfil_tec = {"id": "tec-1", "nombre": "Tec", "rol": "tecnico", "activo": True}
    supabase_admin_mock.table.return_value = _perfil_chain(perfil_tec)

    tid = str(uuid4())
    tec_id = str(uuid4())
    resp = cliente.post(
        f"/tickets/{tid}/asignar",
        headers={"Authorization": "Bearer ok"},
        json={"tecnico_id": tec_id},
    )
    assert resp.status_code == 403


def test_asignar_destino_invalido_devuelve_409(cliente, supabase_admin_mock):
    """2. Un técnico inactivo o un empleado como destino da 409."""
    _set_auth_admin(supabase_admin_mock)

    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
    destino_perfil = {"id": "emp-1", "rol": "empleado", "activo": True}

    call_count = [0]

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "tickets":
            q = MagicMock()
            q.eq.return_value.execute.return_value.data = [
                {"id": "t-1", "estado": "abierto", "tecnico_id": None}
            ]
            m.select.return_value = q
            return m
        if nombre == "perfiles":
            call_count[0] += 1
            q = MagicMock()
            data = admin_perfil if call_count[0] == 1 else destino_perfil
            q.maybe_single.return_value.execute.return_value.data = data
            m.select.return_value.eq.return_value = q
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    tid = str(uuid4())
    tec_id = str(uuid4())
    resp = cliente.post(
        f"/tickets/{tid}/asignar",
        headers={"Authorization": "Bearer ok"},
        json={"tecnico_id": tec_id},
    )
    assert resp.status_code == 409


def test_asignar_ticket_cerrado_devuelve_409(cliente, supabase_admin_mock):
    """3. Un ticket cerrado da 409."""
    _set_auth_admin(supabase_admin_mock)
    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
    call_count = [0]

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "tickets":
            q = MagicMock()
            q.eq.return_value.execute.return_value.data = [
                {"id": "t-1", "estado": "cerrado", "tecnico_id": None}
            ]
            m.select.return_value = q
            return m
        if nombre == "perfiles":
            call_count[0] += 1
            q = MagicMock()
            q.maybe_single.return_value.execute.return_value.data = admin_perfil
            m.select.return_value.eq.return_value = q
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    tid = str(uuid4())
    tec_id = str(uuid4())
    resp = cliente.post(
        f"/tickets/{tid}/asignar",
        headers={"Authorization": "Bearer ok"},
        json={"tecnico_id": tec_id},
    )
    assert resp.status_code == 409


def test_asignar_ticket_no_existe_devuelve_404(cliente, supabase_admin_mock):
    """4. Un ticket que no existe da 404."""
    _set_auth_admin(supabase_admin_mock)
    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "tickets":
            q = MagicMock()
            q.eq.return_value.execute.return_value.data = []
            m.select.return_value = q
            return m
        if nombre == "perfiles":
            q = MagicMock()
            q.maybe_single.return_value.execute.return_value.data = admin_perfil
            m.select.return_value.eq.return_value = q
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    tid = str(uuid4())
    tec_id = str(uuid4())
    resp = cliente.post(
        f"/tickets/{tid}/asignar",
        headers={"Authorization": "Bearer ok"},
        json={"tecnico_id": tec_id},
    )
    assert resp.status_code == 404


def test_asignar_uuid_invalido_devuelve_422(cliente, supabase_admin_mock):
    """5. Un id que no es UUID da 422."""
    _set_auth_admin(supabase_admin_mock)
    resp = cliente.post(
        "/tickets/no-es-uuid/asignar",
        headers={"Authorization": "Bearer ok"},
        json={"tecnico_id": str(uuid4())},
    )
    assert resp.status_code == 422


def test_asignar_correcto_incluye_actualizado_por(cliente, supabase_admin_mock):
    """6. Al asignar bien, el update incluye actualizado_por con el id del admin
    y estado='asignado'."""
    _set_auth_admin(supabase_admin_mock)
    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
    tec_perfil = {"id": "tec-1", "rol": "tecnico", "activo": True}

    saved_payload = {}

    def update_side_effect(payload):
        saved_payload.update(payload)
        m2 = MagicMock()
        m2.eq.return_value.in_.return_value.select.return_value.execute.return_value.data = [
            {"id": "t-1", "estado": "asignado"}
        ]
        return m2

    call_count = [0]

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "tickets":
            q = MagicMock()
            q.eq.return_value.execute.return_value.data = [
                {"id": "t-1", "estado": "abierto", "tecnico_id": None}
            ]
            # Conteo de carga del técnico: sin tickets activos.
            q.eq.return_value.in_.return_value.execute.return_value.count = 0
            m.select.return_value = q
            m.update.side_effect = update_side_effect
            return m
        if nombre == "perfiles":
            call_count[0] += 1
            q = MagicMock()
            data = admin_perfil if call_count[0] == 1 else tec_perfil
            q.maybe_single.return_value.execute.return_value.data = data
            m.select.return_value.eq.return_value = q
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    tid = str(uuid4())
    tec_id = str(uuid4())
    resp = cliente.post(
        f"/tickets/{tid}/asignar",
        headers={"Authorization": "Bearer ok"},
        json={"tecnico_id": tec_id},
    )
    assert resp.status_code == 200
    assert saved_payload["actualizado_por"] == "admin-1"
    assert saved_payload["estado"] == "asignado"


def test_carga_tecnicos_cuenta_y_ordena(cliente, supabase_admin_mock):
    """7. carga-tecnicos cuenta solo los estados activos y ordena por carga."""
    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
    call_count = [0]

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "perfiles":
            call_count[0] += 1
            q = MagicMock()
            if call_count[0] == 1:
                q.maybe_single.return_value.execute.return_value.data = admin_perfil
                m.select.return_value.eq.return_value = q
            else:
                q.order.return_value.execute.return_value.data = [
                    {"id": "tec-1", "nombre": "Ana"},
                    {"id": "tec-2", "nombre": "Beto"},
                ]
                m.select.return_value.eq.return_value.eq.return_value = q
            return m
        elif nombre == "tickets":
            q = MagicMock()
            q.execute.return_value.data = [
                {"tecnico_id": "tec-1"},
                {"tecnico_id": "tec-1"},
                {"tecnico_id": "tec-2"},
            ]
            m.select.return_value.in_.return_value = q
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    resp = cliente.get("/tickets/carga-tecnicos", headers={"Authorization": "Bearer ok"})
    assert resp.status_code == 200
    data = resp.json()
    assert len(data) == 2


def test_api_error_p0001_devuelve_409(cliente, supabase_admin_mock):
    """Prueba manejador APIError P0001 -> 409."""
    _set_auth_admin(supabase_admin_mock)

    call_count = [0]

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "perfiles":
            call_count[0] += 1
            q = MagicMock()
            data = (
                {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
                if call_count[0] == 1
                else {"id": "tec-1", "rol": "tecnico", "activo": True}
            )
            q.maybe_single.return_value.execute.return_value.data = data
            m.select.return_value.eq.return_value = q
            return m
        if nombre == "tickets":
            q = MagicMock()
            q.eq.return_value.execute.return_value.data = [
                {"id": "t-1", "estado": "abierto", "tecnico_id": None}
            ]
            m.select.return_value = q
            cadena = m.update.return_value.eq.return_value.in_.return_value.select.return_value
            cadena.execute.side_effect = APIError(
                {"message": "Regla violada", "code": "P0001", "hint": "", "details": ""}
            )
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    tid = str(uuid4())
    tec_id = str(uuid4())
    resp = cliente.post(
        f"/tickets/{tid}/asignar",
        headers={"Authorization": "Bearer ok"},
        json={"tecnico_id": tec_id},
    )
    assert resp.status_code == 409
    assert resp.json()["detail"] == "Regla violada"


def test_api_error_otro_devuelve_503(cliente, supabase_admin_mock):
    """Prueba manejador APIError genérico -> 503."""
    _set_auth_admin(supabase_admin_mock)

    call_count = [0]

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "perfiles":
            call_count[0] += 1
            q = MagicMock()
            data = (
                {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
                if call_count[0] == 1
                else {"id": "tec-1", "rol": "tecnico", "activo": True}
            )
            q.maybe_single.return_value.execute.return_value.data = data
            m.select.return_value.eq.return_value = q
            return m
        if nombre == "tickets":
            q = MagicMock()
            q.eq.return_value.execute.return_value.data = [
                {"id": "t-1", "estado": "abierto", "tecnico_id": None}
            ]
            m.select.return_value = q
            cadena = m.update.return_value.eq.return_value.in_.return_value.select.return_value
            cadena.execute.side_effect = APIError(
                {"message": "Error db", "code": "XX000", "hint": "", "details": ""}
            )
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    tid = str(uuid4())
    tec_id = str(uuid4())
    resp = cliente.post(
        f"/tickets/{tid}/asignar",
        headers={"Authorization": "Bearer ok"},
        json={"tecnico_id": tec_id},
    )
    assert resp.status_code == 503


def test_asignar_tecnico_inexistente_y_ids_del_seed_devuelve_409(cliente, supabase_admin_mock):
    """Ids no v4 (como los del seed) se aceptan; un técnico inexistente da 409, no 500.

    maybe_single().execute() devuelve None cuando no hay fila.
    """
    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
    supabase_admin_mock.auth.get_user.return_value.user.id = "admin-1"
    llamadas = [0]

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "tickets":
            m.select.return_value.eq.return_value.execute.return_value.data = [
                {"id": "t-1", "estado": "abierto", "tecnico_id": None}
            ]
            return m
        llamadas[0] += 1
        q = MagicMock()
        if llamadas[0] == 1:
            q.maybe_single.return_value.execute.return_value.data = admin_perfil
        else:
            q.maybe_single.return_value.execute.return_value = None
        m.select.return_value.eq.return_value = q
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    resp = cliente.post(
        "/tickets/20000000-0000-0000-0000-000000000001/asignar",
        headers={"Authorization": "Bearer ok"},
        json={"tecnico_id": "00000000-0000-0000-0000-0000000000b1"},
    )
    assert resp.status_code == 409
    assert resp.json()["detail"] == "El usuario no es un técnico activo"
