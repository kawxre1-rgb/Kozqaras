"""Дауыспен басқару және дауыс жасау."""
import base64

from fastapi import APIRouter, UploadFile, File, Form, HTTPException
from services.gemini_service import GeminiError, generate
from services.tts_service import synthesize_b64

router = APIRouter()

MODES = ["describe_scene", "product", "medicine", "walk", "find_object", "read_text", "translate"]

COMMAND_PROMPT = """The audio is a spoken command to Kozqaras, a camera assistant for blind people. The person may speak Kazakh, Russian, English or Turkish.
Modes: read_text (read text), describe_scene (what is in front), walk (walking, obstacles, buses and cars: route number, plate, colour), find_object (find an object), product (product assistant: price, expiry, ingredients), medicine (medicine assistant: what a medicine is for, expiry, warnings), translate (translate text).
Map the request to ONE action:
- "mode": switch mode; set "mode". If they say what to find, or which bus / car they are waiting for (then mode walk), set "target" in their words.
- "shoot": take a photo now ("түсір", "сфотографируй", "что там", "look").
- "ask": a question about the current photo{photo_note}; set "question".
- "repeat", "stop", "sos", "live" (start continuous mode), "settings", "bigger_text", "smaller_text", "language" (set "language" to kk, ru, en or tr), or "none" if unclear.
Return ONLY JSON: {{"action":string,"mode":string|null,"target":string|null,"question":string|null,"language":string|null,"heard":string}}. "heard" = what you heard, in the original language."""

MIME = {"m4a": "audio/mp4", "mp4": "audio/mp4", "aac": "audio/aac", "wav": "audio/wav", "ogg": "audio/ogg", "mp3": "audio/mpeg", "webm": "audio/webm"}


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
    if result.get("mode") == "bus":
        result["mode"] = "walk"
    if result.get("mode") not in MODES:
        result["mode"] = None
    result["success"] = True
    return result


TRANSCRIBE_PROMPT = """The audio is a person answering the question "Which bus or car are you waiting for?" (Kazakh, Russian, English or Turkish).
Return ONLY JSON: {{"heard":string,"target":string|null}}. "heard" = exactly what they said. "target" = a short description of the vehicle
in {lang_name}: route number and type (e.g. "37 bus"), or plate / colour / brand of a car (e.g. "white Toyota, 123 ABC 02"). Write numbers as digits.
If nothing useful was said, target is null."""

LANGS = {"kk": "Kazakh", "ru": "Russian", "en": "English", "tr": "Turkish"}


@router.post("/transcribe")
async def transcribe(audio: UploadFile = File(...), language: str = Form("kk")):
    """Адам күтіп тұрған көлікті дауыспен айтады: «37 автобус», «ақ Тойота»."""
    data = await audio.read()
    if not data:
        raise HTTPException(status_code=400, detail="The uploaded audio is empty.")
    ext = (audio.filename or "speech.m4a").rsplit(".", 1)[-1].lower()
    mime = (audio.content_type or "").split(";")[0] if (audio.content_type or "").startswith("audio/") else MIME.get(ext, "audio/mp4")
    try:
        r = await generate([
            {"text": TRANSCRIBE_PROMPT.format(lang_name=LANGS.get(language, "Kazakh"))},
            {"inlineData": {"mimeType": mime, "data": base64.b64encode(data).decode()}},
        ])
    except GeminiError as e:
        return {"success": False, "error": e.kind, "heard": "", "target": None}
    t = r.get("target")
    return {"success": True, "heard": str(r.get("heard") or ""), "target": str(t).strip() if t else None}


@router.post("/tts")
async def tts(text: str = Form(...), language: str = Form("kk"), speed: float = Form(1.0)):
    """Кез келген мәтінді дауысқа айналдыру (интерфейс хабарламалары үшін)."""
    audio = await synthesize_b64(text[:1500], language, speed)
    return {"success": audio is not None, "audio_base64": audio}
