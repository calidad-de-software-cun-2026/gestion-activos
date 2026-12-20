# Pruebas de autenticación.
# Capa: tests backend; valida /mi/contrasena.

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.modules.auth.router import router
from app.core.seguridad import usuario_actual
from app.core.supabase import obtener_supabase_admin


class _Resp:
    def __init__(self, data):
        self.data = data


class _TablaPerfiles:
    def __init__(self, db):
        self.db = db
        self._filtros = {}

    def update(self, cambios):
        self.db.updates.append(cambios)
        return self

    def eq(self, campo, valor):
        self._filtros[campo] = valor
        return self

    def execute(self):
        uid = self._filtros.get("id")
        fila = self.db.perfiles.get(uid)
        if not fila:
            return _Resp([])
        fila.update(self.db.updates[-1] if self.db.updates else {})
        return _Resp([fila.copy()])


class _AuthAdmin:
    def __init__(self, db):
        self.db = db

    def update_user_by_id(self, uid, payload):
        self.db.auth_updates.append((uid, payload))
        if self.db.fallar_auth:
            raise RuntimeError("auth caído")
        return {"ok": True}


class _Auth:
    def __init__(self, db):
        self.admin = _AuthAdmin(db)


class FakeSupabase:
    def __init__(self):
        self.perfiles = {"u1": {"id": "u1", "debe_cambiar_contrasena": True}}
        self.updates = []
        self.auth_updates = []
        self.rpc_calls = []
        self.fallar_auth = False
        self.fallar_rpc = False

    def table(self, nombre):
        assert nombre == "perfiles"
        return _TablaPerfiles(self)

    def rpc(self, nombre, params):
        self.rpc_calls.append((nombre, params))
        if self.fallar_rpc:
            raise RuntimeError("rpc no disponible")
        # Simula función SQL: marca y retorna true.
        uid = params["p_usuario_id"]
        fila = self.perfiles.get(uid)
        if fila and fila.get("debe_cambiar_contrasena"):
            fila["debe_cambiar_contrasena"] = False
            return type("R", (), {"execute": lambda self: _Resp(True)})()
        return type("R", (), {"execute": lambda self: _Resp(False)})()

    @property
    def auth(self):
        return _Auth(self)


def _cliente(fake):
    app = FastAPI()
    app.include_router(router)
    app.dependency_overrides[usuario_actual] = lambda: {"id": "u1", "nombre": "Ana", "rol": "empleado", "activo": True}
    app.dependency_overrides[obtener_supabase_admin] = lambda: fake
    return TestClient(app)


def test_cambiar_contrasena_propia_ok():
    fake = FakeSupabase()
    r = _cliente(fake).post("/mi/contrasena", json={"contrasena_nueva": "NuevaClaveSegura123"})
    assert r.status_code == 200
    assert r.json() == {"ok": True}
    assert fake.auth_updates == [("u1", {"password": "NuevaClaveSegura123"})]
    assert fake.perfiles["u1"]["debe_cambiar_contrasena"] is False


from app.core.errores import ErrorDeNegocio, manejar_error_de_negocio


def test_cambiar_contrasena_propia_falla_auth():
    fake = FakeSupabase()
    fake.fallar_auth = True
    app = FastAPI()
    app.include_router(router)
    app.add_exception_handler(ErrorDeNegocio, manejar_error_de_negocio)
    app.dependency_overrides[usuario_actual] = lambda: {"id": "u1", "nombre": "Ana", "rol": "empleado", "activo": True}
    app.dependency_overrides[obtener_supabase_admin] = lambda: fake
    r = TestClient(app).post("/mi/contrasena", json={"contrasena_nueva": "NuevaClaveSegura123"})
    assert r.status_code == 503
    # No debe limpiar la marca si no cambió la contraseña.
    assert fake.perfiles["u1"]["debe_cambiar_contrasena"] is True
