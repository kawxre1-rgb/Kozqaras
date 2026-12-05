"""Дауыспен басқару және дауыс жасау."""
import base64

from fastapi import APIRouter, UploadFile, File, Form, HTTPException
from services.gemini_service import GeminiError, generate
from services.tts_service import synthesize_b64

router = APIRouter()

MODES = ["read_text", "describe_scene", "walk", "find_object", "bus", "product", "translate"]

COMMAND_PROMPT = """The audio is a spoken command to SeeForMe, a camera assistant for blind people. The person may speak Kazakh, Russian or English.
Modes: read_text (read text), describe_scene (what is in front), walk (walking, obstacles), find_object (find an object), bus (bus number), product (product assistant: price, expiry, ingredients), translate (translate text).
Map the request to ONE action:
- "mode": switch mode; set "mode". If they say what to find, set "target" in their words.
- "shoot": take a photo now ("түсір", "сфотографируй", "что там", "look").
- "ask": a question about the current photo{photo_note}; set "question".
- "repeat", "stop", "sos", "live" (start continuous mode), "settings", "bigger_text", "smaller_text", "language" (set "language" to kk, ru or en), or "none" if unclear.
Return ONLY JSON: {{"action":string,"mode":string|null,"target":string|null,"question":string|null,"language":string|null,"heard":string}}. "heard" = what you heard, in the original language."""

MIME = {"m4a": "audio/mp4", "mp4": "audio/mp4", "aac": "audio/aac", "wav": "audio/wav", "ogg": "audio/ogg", "mp3": "audio/mpeg"}


@router.post("/voice-command")
async def voice_command(audio: UploadFile = File(...), has_photo: bool = Form(False)):
    data = await audio.read()
    if not data:
        raise HTTPException(status_code=400, detail="The uploaded audio is empty.")
    ext = (audio.filename or "cmd.m4a").rsplit(".", 1)[-1].lower()
    prompt = COMMAND_PROMPT.format(photo_note="" if has_photo else " (no photo yet: prefer shoot)")
    try:
        result = await generate([
            {"text": prompt},
            {"inlineData": {"mimeType": MIME.get(ext, "audio/mp4"), "data": base64.b64encode(data).decode()}},
        ])
    except GeminiError as e:
        return {"success": False, "action": "none", "error": e.kind, "heard": ""}
    if result.get("mode") not in MODES:
        result["mode"] = None
    result["success"] = True
    return result


@router.post("/tts")
async def tts(text: str = Form(...), language: str = Form("kk"), speed: float = Form(1.0)):
    """Кез келген мәтінді дауысқа айналдыру (интерфейс хабарламалары үшін)."""
    audio = await synthesize_b64(text[:1500], language, speed)
    return {"success": audio is not None, "audio_base64": audio}
