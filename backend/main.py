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

@app.middleware("http")
async def voice_choice(request, call_next):
    """Браузер таңдаған дауыс түрі (әйел / ер) барлық жауаптарға қолданылады."""
    from services.tts_service import voice_gender
    v = request.headers.get("x-voice")
    voice_gender.set(v if v in ("m", "issai") else "f")
    return await call_next(request)

app.include_router(reader.router, prefix="/api", tags=["Text"])
app.include_router(vision.router, prefix="/api", tags=["Vision"])
app.include_router(voice.router, prefix="/api", tags=["Voice"])
app.include_router(assistant.router, prefix="/api", tags=["Assistant"])

@app.get("/api/health")
async def health():
    from services.gemini_service import is_configured, key_count
    from services import fallback_service
    from services.tts_service import issai_status
    return {"success": True, "service": "Kozqaras API", "status": "running", "ai": is_configured() or fallback_service.is_configured(),
            "keys": key_count(), "fallback": fallback_service.names() or None, "issai": issai_status()}

# ---------- Сайт (/) және веб-қосымша (/app) ----------
import os
from fastapi.staticfiles import StaticFiles

# Маңызды: бұл жол ең соңында тұруы керек, әйтпесе /api жолдарын жабады
from fastapi.responses import RedirectResponse


@app.get("/", include_in_schema=False)
async def root():
    """Басты бет — бірден қосымша ашылады (таныстыру беті: /index.html)."""
    return RedirectResponse("/app/")


app.mount("/", StaticFiles(directory=os.path.join(os.path.dirname(os.path.abspath(__file__)), "web"), html=True), name="site")
