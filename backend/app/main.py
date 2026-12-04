from postgrest.exceptions import APIError
from fastapi.responses import JSONResponse
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.core.config import obtener_configuracion
from app.core.errores import ErrorDeNegocio, manejar_error_de_negocio
from app.modules.auth.router import router as auth_router
from app.modules.usuarios.router import router as usuarios_router
from app.modules.tickets.router import router as tickets_router
from app.modules.equipos.router import router as equipos_router

async def manejar_api_error(request, exc: APIError):
    code = getattr(exc, "code", None)
    msg = getattr(exc, "message", None)
    if not msg and isinstance(exc.args, tuple) and len(exc.args) > 0:
        arg0 = exc.args[0]
        if isinstance(arg0, dict):
            code = arg0.get("code") or code
            msg = arg0.get("message") or str(arg0)
        else:
            msg = str(arg0)
    if code == "P0001":
        return JSONResponse(status_code=409, content={"detail": str(msg)})
    return JSONResponse(status_code=503, content={"detail": "No se pudo completar la operación en la base de datos"})

def crear_app() -> FastAPI:
    app = FastAPI(title="Gestión de Activos API", version="1.0.0")

    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )
    app.add_exception_handler(ErrorDeNegocio, manejar_error_de_negocio)
    app.add_exception_handler(APIError, manejar_api_error)

    @app.get("/salud")
    def salud():
        return {"estado": "ok"}

    app.include_router(auth_router)
    app.include_router(usuarios_router)
    app.include_router(tickets_router)
    app.include_router(equipos_router)
    return app

app = crear_app()
