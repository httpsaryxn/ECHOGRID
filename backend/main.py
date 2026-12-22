"""EchoGrid Backend API (FastAPI).

Milestone 1: Core app shell, health check, and modular router placeholders.
Full PostGIS deduplication, Gemini Vision floorplan parsing, and mission APIs
are implemented in subsequent milestones per instructions.md.
"""

from __future__ import annotations

import os

from dotenv import load_dotenv
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from routes import buildings, hazards, missions, sos

load_dotenv()

app = FastAPI(
    title="EchoGrid API",
    version="0.1.0",
    description="Offline-first disaster response and 3D building rescue backend.",
)

raw_origins = os.getenv("ALLOWED_ORIGINS", "*")
allowed_origins = [origin.strip() for origin in raw_origins.split(",") if origin.strip()]

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins or ["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health", tags=["system"])
def health_check() -> dict[str, str]:
    """Health check endpoint."""
    return {"status": "ok", "service": "echogrid-api", "milestone": "1"}


app.include_router(sos.router)
app.include_router(buildings.router)
app.include_router(missions.router)
app.include_router(hazards.router)

