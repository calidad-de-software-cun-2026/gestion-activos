# Pruebas de seguridad y autenticación del backend.
# Capa: tests; valida RF-01 y control de acceso por rol.

from fastapi import Depends

from app.core.seguridad import requiere_rol


def _configurar_perfil(supabase_admin_mock, perfil):
    """Configura la respuesta encadenada de supabase.table(...).maybe_single()."""

    consulta = supabase_admin_mock.table.return_value.select.return_value.eq.return_value
    consulta.maybe_single.return_value.execute.return_value.data = perfil


def test_sin_authorization_devuelve_401_o_403(cliente):
    """RF-01: sin header Authorization la ruta protegida rechaza la petición."""

    respuesta = cliente.get("/yo")

    # HTTPBearer(auto_error=True) devuelve 403 cuando falta credencial en FastAPI.
    assert respuesta.status_code in {401, 403}


def test_token_invalido_devuelve_401(cliente, supabase_admin_mock):
    """RF-01: token inválido no debe exponer 500, debe responder 401."""

    supabase_admin_mock.auth.get_user.side_effect = Exception("token inválido")

    respuesta = cliente.get("/yo", headers={"Authorization": "Bearer token-malo"})

    assert respuesta.status_code == 401


def test_usuario_sin_perfil_devuelve_403(cliente, supabase_admin_mock):
    """RF-01: usuario autenticado sin perfil activo/registrado no accede."""

    supabase_admin_mock.auth.get_user.return_value.user.id = "u-1"
    _configurar_perfil(supabase_admin_mock, None)

    respuesta = cliente.get("/yo", headers={"Authorization": "Bearer token-ok"})

    assert respuesta.status_code == 403


def test_usuario_inactivo_devuelve_403(cliente, supabase_admin_mock):
    """RF-01: usuario desactivado no accede a endpoints protegidos."""

    supabase_admin_mock.auth.get_user.return_value.user.id = "u-2"
    _configurar_perfil(
        supabase_admin_mock,
        {"id": "u-2", "nombre": "Inactivo", "rol": "empleado", "activo": False},
    )

    respuesta = cliente.get("/yo", headers={"Authorization": "Bearer token-ok"})

    assert respuesta.status_code == 403


def test_usuario_activo_devuelve_200_y_rol(cliente, supabase_admin_mock):
    """RF-01: usuario activo recibe su identidad y rol."""

    supabase_admin_mock.auth.get_user.return_value.user.id = "u-3"
    _configurar_perfil(
        supabase_admin_mock,
        {"id": "u-3", "nombre": "Ana", "rol": "admin", "activo": True},
    )

    respuesta = cliente.get("/yo", headers={"Authorization": "Bearer token-ok"})

    assert respuesta.status_code == 200
    assert respuesta.json() == {"id": "u-3", "nombre": "Ana", "rol": "admin"}


def test_requiere_rol_permite_admin_y_rechaza_tecnico(cliente, supabase_admin_mock):
    """RF-01: control de rol permite admin y rechaza técnico en endpoint admin."""

    app = cliente.app

    @app.get("/solo-admin-test")
    def solo_admin(perfil=Depends(requiere_rol("admin"))):
        return {"ok": True, "rol": perfil["rol"]}

    supabase_admin_mock.auth.get_user.return_value.user.id = "u-tec"
    _configurar_perfil(
        supabase_admin_mock,
        {"id": "u-tec", "nombre": "Tomás", "rol": "tecnico", "activo": True},
    )
    respuesta_tecnico = cliente.get(
        "/solo-admin-test",
        headers={"Authorization": "Bearer token-ok"},
    )
    assert respuesta_tecnico.status_code == 403

    supabase_admin_mock.auth.get_user.return_value.user.id = "u-admin"
    _configurar_perfil(
        supabase_admin_mock,
        {"id": "u-admin", "nombre": "Ana", "rol": "admin", "activo": True},
    )
    respuesta_admin = cliente.get(
        "/solo-admin-test",
        headers={"Authorization": "Bearer token-ok"},
    )
    assert respuesta_admin.status_code == 200
    assert respuesta_admin.json()["rol"] == "admin"


def test_falla_de_base_de_datos_devuelve_503(cliente, supabase_admin_mock):
    """RF-01: si la BD falla con un token válido, responde 503 y no 'token inválido'."""

    supabase_admin_mock.auth.get_user.return_value.user.id = "u-4"
    consulta = supabase_admin_mock.table.return_value.select.return_value.eq.return_value
    consulta.maybe_single.return_value.execute.side_effect = Exception("BD caída")

    respuesta = cliente.get("/yo", headers={"Authorization": "Bearer token-ok"})

    assert respuesta.status_code == 503
