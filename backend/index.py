# Punto de entrada para Vercel: expone la app FastAPI como función.
# Capa: despliegue; en local se sigue usando `uvicorn app.main:app`.

from app.main import app  # noqa: F401
