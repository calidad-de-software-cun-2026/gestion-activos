# Punto de entrada de la API FastAPI.
# Capa: aplicación; registra CORS, salud y routers.

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.config import obtener_configuracion
from app.modules.auth.router import router as auth_router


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

    @app.get("/salud")
    def salud():
        """Endpoint público de salud. Usado por monitoreo/despliegue."""

        return {"estado": "ok"}

    app.include_router(auth_router)
    return app


app = crear_app()
