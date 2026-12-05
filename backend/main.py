from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from routers import reader, vision, voice

app = FastAPI(
    title="SeeForMe AI API",
    description="Backend API for the SeeForMe AI accessibility mobile app.",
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

@app.get("/api/health")
async def health():
    from services.gemini_service import is_configured
    return {"success": True, "service": "SeeForMe AI API", "status": "running", "ai": is_configured()}
