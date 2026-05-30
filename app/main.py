"""API mínima para el seminario de despliegue cloud.

A propósito chiquita: el foco del ejercicio es el deploy y la portabilidad,
no la lógica de la app.
"""

from __future__ import annotations

import os
from datetime import datetime, timezone

from fastapi import FastAPI

app = FastAPI(title="Seminario Cloud Deploy", version="1.0.0")


@app.get("/")
def root() -> dict[str, str]:
    return {"mensaje": "API en la nube", "version": "1.0.0"}


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/whoami")
def whoami() -> dict[str, str]:
    return {
        "project": os.getenv("GCP_PROJECT", "unknown"),
        "region": os.getenv("GCP_REGION", "unknown"),
        "timestamp": datetime.now(timezone.utc).isoformat(),
    }


if __name__ == "__main__":
    import uvicorn

    port = int(os.getenv("PORT", "8080"))
    uvicorn.run(app, host="0.0.0.0", port=port)
