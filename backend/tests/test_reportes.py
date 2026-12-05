# Pruebas del módulo reportes y asignación automática. Capa: tests (RF-11/RF-12).
from unittest.mock import MagicMock
from uuid import uuid4

from app.modules.tickets.service import elegir_tecnico


def _set_auth_admin(supabase_admin_mock):
    supabase_admin_mock.auth.get_user.return_value.user.id = "admin-1"
    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
    q = MagicMock()
    q.maybe_single.return_value.execute.return_value.data = admin_perfil
    m = MagicMock()
    m.select.return_value.eq.return_value = q
    supabase_admin_mock.table.return_value = m


def _set_auth_empleado(supabase_admin_mock):
    supabase_admin_mock.auth.get_user.return_value.user.id = "emp-1"
    emp_perfil = {"id": "emp-1", "nombre": "Emp", "rol": "empleado", "activo": True}
    q = MagicMock()
    q.maybe_single.return_value.execute.return_value.data = emp_perfil
    m = MagicMock()
    m.select.return_value.eq.return_value = q
    supabase_admin_mock.table.return_value = m


def test_elegir_tecnico_lista_vacia():
    """RF-12: elegir_tecnico devuelve None si la lista está vacía."""
    assert elegir_tecnico([]) is None


def test_elegir_tecnico_uno_solo():
    """RF-12: elegir_tecnico devuelve el único técnico disponible."""
    cargas = [{"id": "t1", "nombre": "Ana", "activos": 2}]
    assert elegir_tecnico(cargas)["id"] == "t1"


def test_elegir_tecnico_menor_carga():
    """RF-12: elegir_tecnico elige al técnico con menor carga de tickets."""
    cargas = [
        {"id": "t1", "nombre": "Ana", "activos": 3},
        {"id": "t2", "nombre": "Beto", "activos": 1},
    ]
    assert elegir_tecnico(cargas)["id"] == "t2"


def test_elegir_tecnico_empate_por_nombre():
    """RF-12: ante empate de carga, se rompe por nombre alfabéticamente (case-insensitive)."""
    cargas = [
        {"id": "t1", "nombre": "Zacarías", "activos": 1},
        {"id": "t2", "nombre": "ana", "activos": 1},
        {"id": "t3", "nombre": "CARLOS", "activos": 1},
    ]
    # "ana" < "carlos" < "zacarías"
    assert elegir_tecnico(cargas)["id"] == "t2"


def test_reportes_resumen_empleado_403(cliente, supabase_admin_mock):
    """RF-11: un empleado que llama a /reportes/resumen recibe 403."""
    _set_auth_empleado(supabase_admin_mock)
    resp = cliente.get("/reportes/resumen?dias=30", headers={"Authorization": "Bearer ok"})
    assert resp.status_code == 403


def test_reportes_resumen_dias_invalidos_422(cliente, supabase_admin_mock):
    """RF-11: dias=0 o dias=400 responden 422 por validación de query."""
    _set_auth_admin(supabase_admin_mock)
    resp0 = cliente.get("/reportes/resumen?dias=0", headers={"Authorization": "Bearer ok"})
    assert resp0.status_code == 422

    resp400 = cliente.get("/reportes/resumen?dias=400", headers={"Authorization": "Bearer ok"})
    assert resp400.status_code == 422


def test_reportes_resumen_admin_ok(cliente, supabase_admin_mock):
    """RF-11: admin recibe 200 con el resumen de la BD."""
    _set_auth_admin(supabase_admin_mock)
    mock_data = {
        "dias": 30,
        "tickets_por_estado": {
            "abierto": 1,
            "asignado": 1,
            "en_proceso": 0,
            "resuelto": 0,
            "cerrado": 0,
        },
        "equipos_por_estado": {
            "disponible": 4,
            "asignado": 2,
            "en_mantenimiento": 0,
            "dado_de_baja": 0,
        },
        "pendientes_por_prioridad": {"baja": 0, "media": 1, "alta": 0},
        "creados_en_periodo": 1,
        "cerrados_en_periodo": 0,
        "horas_promedio_cierre": None,
        "mantenimientos_en_periodo": {"preventivo": 0, "correctivo": 0},
        "equipos_con_mas_tickets": [],
    }
    supabase_admin_mock.rpc.return_value.execute.return_value.data = mock_data

    resp = cliente.get("/reportes/resumen?dias=30", headers={"Authorization": "Bearer ok"})
    assert resp.status_code == 200
    assert resp.json()["dias"] == 30
    assert resp.json()["tickets_por_estado"]["abierto"] == 1


def test_asignar_auto_ticket_no_existe_404(cliente, supabase_admin_mock):
    """RF-12: asignar-auto en ticket inexistente da 404."""
    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
    supabase_admin_mock.auth.get_user.return_value.user.id = "admin-1"

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "perfiles":
            q = MagicMock()
            q.maybe_single.return_value.execute.return_value.data = admin_perfil
            m.select.return_value.eq.return_value = q
            return m
        if nombre == "tickets":
            q = MagicMock()
            q.eq.return_value.execute.return_value.data = []
            m.select.return_value = q
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect
    tid = str(uuid4())
    resp = cliente.post(f"/tickets/{tid}/asignar-auto", headers={"Authorization": "Bearer ok"})
    assert resp.status_code == 404


def test_asignar_auto_ticket_con_tecnico_409(cliente, supabase_admin_mock):
    """RF-12: asignar-auto en ticket que ya tiene técnico da 409."""
    admin_perfil = {"id": "admin-1", "nombre": "Admin", "rol": "admin", "activo": True}
    supabase_admin_mock.auth.get_user.return_value.user.id = "admin-1"

    def table_side_effect(nombre):
        m = MagicMock()
        if nombre == "perfiles":
            q = MagicMock()
            q.maybe_single.return_value.execute.return_value.data = admin_perfil
            m.select.return_value.eq.return_value = q
            return m
        if nombre == "tickets":
            q = MagicMock()
            q.eq.return_value.execute.return_value.data = [
                {"id": "t-1", "estado": "asignado", "tecnico_id": "tec-1"}
            ]
            m.select.return_value = q
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect
    tid = str(uuid4())
    resp = cliente.post(f"/tickets/{tid}/asignar-auto", headers={"Authorization": "Bearer ok"})
    assert resp.status_code == 409


def test_asignar_auto_sin_tecnicos_activos_409(cliente, supabase_admin_mock):
    """RF-12: asignar-auto sin técnicos activos da 409."""
    _set_auth_admin(supabase_admin_mock)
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
            if call_count[0] == 1:
                # admin check
                q.maybe_single.return_value.execute.return_value.data = {
                    "id": "admin-1",
                    "nombre": "Admin",
                    "rol": "admin",
                    "activo": True,
                }
                m.select.return_value.eq.return_value = q
            else:
                # no active technicians
                q.execute.return_value.data = []
                m.select.return_value.eq.return_value.eq.return_value = q
            return m
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    tid = str(uuid4())
    resp = cliente.post(f"/tickets/{tid}/asignar-auto", headers={"Authorization": "Bearer ok"})
    assert resp.status_code == 409


def test_reportes_resumen_equipo_sin_marca_ni_modelo(cliente, supabase_admin_mock):
    """RF-11: un equipo sin marca ni modelo en el top no rompe la respuesta (son opcionales)."""
    _set_auth_admin(supabase_admin_mock)
    mock_data = {
        "dias": 7,
        "tickets_por_estado": {"abierto": 1},
        "equipos_por_estado": {"disponible": 1},
        "pendientes_por_prioridad": {"media": 1},
        "creados_en_periodo": 1,
        "cerrados_en_periodo": 0,
        "horas_promedio_cierre": None,
        "mantenimientos_en_periodo": {"preventivo": 0, "correctivo": 0},
        "equipos_con_mas_tickets": [
            {
                "id": str(uuid4()),
                "codigo": "EQ-0009",
                "tipo": "Mouse",
                "marca": None,
                "modelo": None,
                "total": 1,
            }
        ],
    }
    supabase_admin_mock.rpc.return_value.execute.return_value.data = mock_data

    resp = cliente.get("/reportes/resumen?dias=7", headers={"Authorization": "Bearer ok"})
    assert resp.status_code == 200
    assert resp.json()["equipos_con_mas_tickets"][0]["marca"] is None
