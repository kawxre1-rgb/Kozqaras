from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from routers import reader, vision, voice, assistant

app = FastAPI(
    title="Kozqaras API",
    description="Kozqaras — AI assistant for blind and low-vision people (website + API).",
    version="0.1.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Restrict to trusted origins before production.
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(reader.router, prefix="/api", tags=["Text"])
app.include_router(vision.router, prefix="/api", tags=["Vision"])
app.include_router(voice.router, prefix="/api", tags=["Voice"])
app.include_router(assistant.router, prefix="/api", tags=["Assistant"])

@app.get("/api/health")
async def health():
    from services.gemini_service import is_configured, key_count
    from services import fallback_service
    return {"success": True, "service": "Kozqaras API", "status": "running", "ai": is_configured() or fallback_service.is_configured(),
            "keys": key_count(), "fallback": fallback_service.names() or None}

# ---------- Сайт (/) және веб-қосымша (/app) ----------
import os
from fastapi.staticfiles import StaticFiles

# Маңызды: бұл жол ең соңында тұруы керек, әйтпесе /api жолдарын жабады
app.mount("/", StaticFiles(directory=os.path.join(os.path.dirname(os.path.abspath(__file__)), "web"), html=True), name="site")
