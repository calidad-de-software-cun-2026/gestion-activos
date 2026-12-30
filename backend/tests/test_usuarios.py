# Pruebas del módulo usuarios.
# Capa: tests; valida reglas RF-02 sin red.

from unittest.mock import MagicMock


def _set_auth_admin(supabase_admin_mock):
    """Configura perfil admin autenticado para dependencia usuario_actual."""
    supabase_admin_mock.auth.get_user.return_value.user.id = "00000000-0000-0000-0000-0000000000a1"


def _perfil_chain(perfiles):
    """Crea mock de tabla perfiles con maybe_single/update por id."""
    m = MagicMock()
    q = MagicMock()

    def eq_side(campo, valor):
        q2 = MagicMock()
        q2.maybe_single.return_value.execute.return_value.data = perfiles.get(valor)
        return q2

    q.eq.side_effect = eq_side
    m.select.return_value = q
    uq = MagicMock()

    def eq_up(campo, valor):
        uq2 = MagicMock()
        base = perfiles.get(valor) or {}
        uq2.execute.return_value.data = [{**base, "activo": False}]
        return uq2

    uq.eq.side_effect = eq_up
    m.update.return_value = uq
    return m


def test_crear_usuario_correo_repetido_devuelve_409(cliente, supabase_admin_mock):
    """RF-02: crear usuario con correo repetido responde 409."""
    _set_auth_admin(supabase_admin_mock)
    perfiles = {
        "00000000-0000-0000-0000-0000000000a1": {
            "id": "00000000-0000-0000-0000-0000000000a1",
            "nombre": "Admin",
            "rol": "admin",
            "activo": True,
        }
    }
    supabase_admin_mock.table.side_effect = lambda n: (
        _perfil_chain(perfiles) if n == "perfiles" else MagicMock()
    )
    supabase_admin_mock.auth.admin.create_user.side_effect = Exception("User already exists")

    resp = cliente.post(
        "/usuarios",
        headers={"Authorization": "Bearer ok"},
        json={
            "nombre": "Ana",
            "correo": "ana@example.com",
            "rol": "empleado",
            "contrasena": "ClaveSegura123!",
        },
    )
    assert resp.status_code == 409


def test_crear_usuario_falla_perfil_borra_auth(cliente, supabase_admin_mock):
    """RF-02: si falla creación de perfil se borra usuario Auth para evitar huérfanos."""
    _set_auth_admin(supabase_admin_mock)
    perfiles = {
        "00000000-0000-0000-0000-0000000000a1": {
            "id": "00000000-0000-0000-0000-0000000000a1",
            "nombre": "Admin",
            "rol": "admin",
            "activo": True,
        }
    }

    def table_side_effect(nombre):
        m = _perfil_chain(perfiles) if nombre == "perfiles" else MagicMock()
        if nombre == "perfiles":
            ins = MagicMock()
            ins.execute.side_effect = Exception("fallo perfil")
            m.insert.return_value = ins
        return m

    supabase_admin_mock.table.side_effect = table_side_effect
    creado = MagicMock()
    creado.user.id = "nuevo-1"
    supabase_admin_mock.auth.admin.create_user.return_value = creado

    resp = cliente.post(
        "/usuarios",
        headers={"Authorization": "Bearer ok"},
        json={
            "nombre": "Ana",
            "correo": "ana@example.com",
            "rol": "empleado",
            "contrasena": "ClaveSegura123!",
        },
    )
    assert resp.status_code == 400
    supabase_admin_mock.auth.admin.delete_user.assert_called_once_with("nuevo-1")


def test_no_puedes_desactivarte_a_ti_mismo(cliente, supabase_admin_mock):
    """RF-02: admin no puede desactivarse a sí mismo."""
    _set_auth_admin(supabase_admin_mock)
    perfiles = {
        "00000000-0000-0000-0000-0000000000a1": {
            "id": "00000000-0000-0000-0000-0000000000a1",
            "nombre": "Admin",
            "rol": "admin",
            "activo": True,
        }
    }
    supabase_admin_mock.table.side_effect = lambda n: (
        _perfil_chain(perfiles) if n == "perfiles" else MagicMock()
    )
    resp = cliente.post(
        "/usuarios/00000000-0000-0000-0000-0000000000a1/desactivar",
        headers={"Authorization": "Bearer ok"},
    )
    assert resp.status_code == 409


def test_empleado_con_equipos_no_se_desactiva(cliente, supabase_admin_mock):
    """RF-02: empleado con equipos asignados no se desactiva."""
    _set_auth_admin(supabase_admin_mock)
    perfiles = {
        "00000000-0000-0000-0000-0000000000a1": {
            "id": "00000000-0000-0000-0000-0000000000a1",
            "nombre": "Admin",
            "rol": "admin",
            "activo": True,
        },
        "00000000-0000-0000-0000-0000000000e1": {
            "id": "00000000-0000-0000-0000-0000000000e1",
            "nombre": "Elena",
            "rol": "empleado",
            "activo": True,
        },
    }

    def table_side_effect(nombre):
        if nombre == "perfiles":
            return _perfil_chain(perfiles)
        if nombre == "equipos":
            m = MagicMock()
            m.select.return_value.eq.return_value.limit.return_value.execute.return_value.data = [
                {"id": "00000000-0000-0000-0000-0000000000f1"}
            ]
            return m
        return MagicMock()

    supabase_admin_mock.table.side_effect = table_side_effect

    resp = cliente.post(
        "/usuarios/00000000-0000-0000-0000-0000000000e1/desactivar",
        headers={"Authorization": "Bearer ok"},
    )
    assert resp.status_code == 409


def test_desactivar_llama_ban_duration(cliente, supabase_admin_mock):
    """RF-02: desactivar bloquea usuario en Auth con ban_duration."""
    _set_auth_admin(supabase_admin_mock)
    perfiles = {
        "00000000-0000-0000-0000-0000000000a1": {
            "id": "00000000-0000-0000-0000-0000000000a1",
            "nombre": "Admin",
            "rol": "admin",
            "activo": True,
        },
        "00000000-0000-0000-0000-0000000000e2": {
            "id": "00000000-0000-0000-0000-0000000000e2",
            "nombre": "Elena",
            "rol": "empleado",
            "activo": True,
        },
    }

    def table_side_effect(nombre):
        if nombre == "perfiles":
            return _perfil_chain(perfiles)
        if nombre == "equipos":
            m = MagicMock()
            q = MagicMock()
            q.eq.return_value.limit.return_value.execute.return_value.data = []
            m.select.return_value = q
            return m
        return MagicMock()

    supabase_admin_mock.table.side_effect = table_side_effect

    resp = cliente.post(
        "/usuarios/00000000-0000-0000-0000-0000000000e2/desactivar",
        headers={"Authorization": "Bearer ok"},
    )
    assert resp.status_code == 200
    supabase_admin_mock.auth.admin.update_user_by_id.assert_called_once_with(
        "00000000-0000-0000-0000-0000000000e2", {"ban_duration": "876000h"}
    )


def test_get_usuarios_con_tecnico_devuelve_403(cliente, supabase_admin_mock):
    """RF-02: endpoint de usuarios solo permite admin."""
    supabase_admin_mock.auth.get_user.return_value.user.id = "00000000-0000-0000-0000-0000000000c1"
    perfiles = {
        "00000000-0000-0000-0000-0000000000c1": {
            "id": "00000000-0000-0000-0000-0000000000c1",
            "nombre": "Tec",
            "rol": "tecnico",
            "activo": True,
        }
    }
    supabase_admin_mock.table.side_effect = lambda n: (
        _perfil_chain(perfiles) if n == "perfiles" else MagicMock()
    )

    resp = cliente.get("/usuarios", headers={"Authorization": "Bearer ok"})
    assert resp.status_code == 403


TEC = "00000000-0000-0000-0000-0000000000c2"
ADMIN = "00000000-0000-0000-0000-0000000000a1"


def _perfiles_con_tecnico():
    return {
        ADMIN: {"id": ADMIN, "nombre": "Admin", "rol": "admin", "activo": True},
        TEC: {"id": TEC, "nombre": "Tomás", "rol": "tecnico", "activo": True},
    }


def test_tecnico_con_tickets_activos_no_se_desactiva(cliente, supabase_admin_mock):
    """RF-02: técnico con tickets asignados o en proceso no se desactiva."""
    _set_auth_admin(supabase_admin_mock)
    perfiles = _perfiles_con_tecnico()

    def table_side_effect(nombre):
        if nombre == "perfiles":
            return _perfil_chain(perfiles)
        if nombre == "tickets":
            m = MagicMock()
            cadena = m.select.return_value.eq.return_value.in_.return_value.limit.return_value
            cadena.execute.return_value.data = [{"id": "t-1"}]
            return m
        return MagicMock()

    supabase_admin_mock.table.side_effect = table_side_effect

    resp = cliente.post(f"/usuarios/{TEC}/desactivar", headers={"Authorization": "Bearer ok"})
    assert resp.status_code == 409
    supabase_admin_mock.auth.admin.update_user_by_id.assert_not_called()


def test_usuario_inexistente_devuelve_404(cliente, supabase_admin_mock):
    """RF-02: maybe_single devuelve None sin filas; debe ser 404, no 500."""
    _set_auth_admin(supabase_admin_mock)
    perfiles = _perfiles_con_tecnico()

    def table_side_effect(nombre):
        m = _perfil_chain(perfiles)
        original = m.select.return_value.eq.side_effect

        def eq_side(campo, valor):
            q = original(campo, valor)
            if valor not in perfiles:
                q.maybe_single.return_value.execute.return_value = None
            return q

        m.select.return_value.eq.side_effect = eq_side
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    resp = cliente.post(
        "/usuarios/00000000-0000-0000-0000-000000000999/activar",
        headers={"Authorization": "Bearer ok"},
    )
    assert resp.status_code == 404


def test_si_falla_el_bloqueo_no_se_modifica_el_perfil(cliente, supabase_admin_mock):
    """RF-02: si Auth no bloquea, no se toca el perfil y se responde con 503."""
    _set_auth_admin(supabase_admin_mock)
    perfiles = {
        ADMIN: {"id": ADMIN, "nombre": "Admin", "rol": "admin", "activo": True},
        "00000000-0000-0000-0000-0000000000e3": {
            "id": "00000000-0000-0000-0000-0000000000e3",
            "nombre": "Elena",
            "rol": "empleado",
            "activo": True,
        },
    }
    tabla_perfiles = _perfil_chain(perfiles)

    def table_side_effect(nombre):
        if nombre == "perfiles":
            return tabla_perfiles
        m = MagicMock()
        m.select.return_value.eq.return_value.limit.return_value.execute.return_value.data = []
        return m

    supabase_admin_mock.table.side_effect = table_side_effect
    supabase_admin_mock.auth.admin.update_user_by_id.side_effect = Exception("auth caído")

    resp = cliente.post(
        "/usuarios/00000000-0000-0000-0000-0000000000e3/desactivar",
        headers={"Authorization": "Bearer ok"},
    )
    assert resp.status_code == 503
    tabla_perfiles.update.assert_not_called()


def test_si_falla_el_perfil_se_revierte_el_bloqueo(cliente, supabase_admin_mock):
    """RF-02: si falla actualizar el perfil tras bloquear en Auth, se revierte el ban."""
    _set_auth_admin(supabase_admin_mock)
    uid = "00000000-0000-0000-0000-0000000000e3"
    perfiles = {
        ADMIN: {"id": ADMIN, "nombre": "Admin", "rol": "admin", "activo": True},
        uid: {
            "id": uid,
            "nombre": "Elena",
            "rol": "empleado",
            "activo": True,
        },
    }
    tabla_perfiles = _perfil_chain(perfiles)
    tabla_perfiles.update.side_effect = Exception("bd caída")

    def table_side_effect(nombre):
        if nombre == "perfiles":
            return tabla_perfiles
        m = MagicMock()
        m.select.return_value.eq.return_value.limit.return_value.execute.return_value.data = []
        return m

    supabase_admin_mock.table.side_effect = table_side_effect

    resp = cliente.post(
        f"/usuarios/{uid}/desactivar",
        headers={"Authorization": "Bearer ok"},
    )
    assert resp.status_code == 503
    supabase_admin_mock.auth.admin.update_user_by_id.assert_any_call(
        uid, {"ban_duration": "876000h"}
    )
    supabase_admin_mock.auth.admin.update_user_by_id.assert_any_call(
        uid, {"ban_duration": "none"}
    )
