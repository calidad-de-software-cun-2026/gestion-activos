# Punto de entrada de la API FastAPI.
# Capa: aplicación; registra CORS, salud, manejadores y routers.

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from postgrest.exceptions import APIError

from app.core.config import obtener_configuracion
from app.core.errores import ErrorDeNegocio, manejar_error_de_bd, manejar_error_de_negocio
from app.modules.auth.router import router as auth_router
from app.modules.equipos.router import router as equipos_router
from app.modules.reportes.router import router as reportes_router
from app.modules.tickets.router import router as tickets_router
from app.modules.usuarios.router import router as usuarios_router


def crear_app() -> FastAPI:
    """Crea y configura la aplicación FastAPI. Usada por uvicorn/tests."""

    configuracion = obtener_configuracion()
    app = FastAPI(title="Gestión de Activos API")

    app.add_middleware(
        CORSMiddleware,
        allow_origins=configuracion.cors_origenes,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )
    app.add_exception_handler(ErrorDeNegocio, manejar_error_de_negocio)
    app.add_exception_handler(APIError, manejar_error_de_bd)

    @app.get("/salud")
    def salud():
        """Endpoint público de salud. Usado por monitoreo/despliegue."""

        return {"estado": "ok"}

    app.include_router(auth_router)
    app.include_router(usuarios_router)
    app.include_router(tickets_router)
    app.include_router(equipos_router)
    app.include_router(reportes_router)
    return app


app = crear_app()
