import re
"""Еркін дауыстық көмекші.

Адам кез келген сұрағын өз сөзімен айтады: «Бұл сүттің бағасы қанша?», «Алдымда кедергі бар ма?»,
«Кілтімді тауып берші», «Шрифтті үлкейт», «Маған көмек керек».
Қосымша бір сұраныспен аудионы + камераның сол сәттегі кадрын жібереді.
AI сұрақты түсініп, не суретке қарап жауап береді, не қосымшаға команда қайтарады.
"""
import base64
import json
from datetime import date

from fastapi import APIRouter, File, Form, UploadFile, HTTPException
from services.gemini_service import GeminiError, generate
from services.tts_service import synthesize_b64
from services.vision_service import LANG_NAMES, ERRORS, LOW_CONFIDENCE, EXPIRED

router = APIRouter()

MODES = ["describe_scene", "product", "medicine", "walk", "find_object", "read_text", "translate"]
MIME = {"m4a": "audio/mp4", "mp4": "audio/mp4", "aac": "audio/aac", "wav": "audio/wav",
        "ogg": "audio/ogg", "webm": "audio/webm", "mp3": "audio/mpeg"}

PROMPT = """You are "Kozqaras", a friendly voice assistant for blind and low-vision people in Kazakhstan.
The AUDIO is what the person just said (Kazakh, Russian, English or Turkish, possibly mixed).{image_note}
Today is {today}. Current app mode: {mode} (modes: describe_scene, product, medicine, walk, find_object, read_text, translate; "walk" also covers buses and cars). {allergen_note} {health_note}
Recent conversation (oldest first): {history}

Decide what the person wants and return ONE action:
- "answer": any question or request that can be answered from the photo or general knowledge
  (read text, what is in front, is the path clear, price, colour, expiry date, which bus, how much money,
  translate, where is my object, how to use this). Look at the photo carefully and answer it.
  For "where is X" set "found" and "direction" (left/center/right). For products check the expiry date
  (set "expired") and the person's allergens. For medicines report ONLY what is printed on the package
  (name, what it is for, expiry, warnings that conflict with the person's conditions), never tell them to take it,
  never invent a dose, and end with advice to check with a pharmacist or doctor.
- "mode": they only want to switch the app mode (set "mode"; "target" if they name an object to find).
  If they say which bus or car they are waiting for ("I am waiting for bus 37", "37 автобусты күтемін", "ақ Тойота"),
  use "mode" with mode "walk" and put the vehicle in "target" (route number, or plate / colour / brand, numbers as digits).
- "sos": they ask for help / emergency / call relatives.
- "stop": stop talking or stop listening. "repeat": repeat the last answer. "live": start continuous mode.
- "bigger_text" / "smaller_text" / "contrast" / "settings".
- "language": switch app language (set "language" to kk, ru, en or tr).
- "none": silence, noise, or speech not addressed to the assistant.

Rules for "speech": reply in {lang_name} only (unless they asked to switch language: then reply in the new language),
short spoken sentences, at most 60 words, no markdown. For commands, a short confirmation.
If the photo is blurry or dark and you need it, say so and give one tip how to hold the phone.
Never identify real people by face. Give no medical advice beyond what is printed.

Return ONLY JSON:
{{"action":string,"heard":string,"speech":string,"mode":string|null,"target":string|null,"language":string|null,
"confidence":integer 0-100,"found":true|false|null,"direction":"left"|"center"|"right"|null,"expired":true|false|null,"allergens":[string]}}"""


MODE_WORDS = [
    ("medicine", r"дәрі|лекарств|таблетк|medicine|pill|ilaç"),
    ("product", r"өнім|тауар|товар|продукт|product|ürün"),
    ("translate", r"аудар|перевод|переведи|translat|çevir"),
    ("read_text", r"мәтін|оқы|текст|читать|прочитай|чтение|read|text|metin|oku"),
    ("find_object", r"зат|табу|тап|найди|найти|поиск|find|bul"),
    ("walk", r"жол|көлік|автобус|дорог|в пути|транспорт|walk|bus|road|yol|otobüs|araç"),
    ("describe_scene", r"айнала|сипатта|вокруг|окружени|around|scene|çevre|etraf"),
]


def quick_mode(text: str) -> str | None:
    t = text.lower()
    for mode, pattern in MODE_WORDS:
        if re.search(r"(?<!\w)(" + pattern + ")", t):
            return mode
    return None


@router.post("/assistant")
async def assistant(
    audio: UploadFile = File(...),
    image: UploadFile | None = File(None),
    language: str = Form("kk"),
    mode: str = Form("describe_scene"),
    history: str = Form("[]"),
    allergens: str = Form(""),
    health: str = Form(""),
    symptom: str = Form(""),
    speak: bool = Form(True),
    speed: float = Form(1.0),
):
    audio_bytes = await audio.read()
    if not audio_bytes:
        raise HTTPException(status_code=400, detail="The uploaded audio is empty.")
    ext = (audio.filename or "speech.m4a").rsplit(".", 1)[-1].lower()
    mime = (audio.content_type or "").split(";")[0] if (audio.content_type or "").startswith("audio/") else MIME.get(ext, "audio/mp4")

    image_bytes = await image.read() if image is not None else b""
    try:
        hist = json.loads(history)[-6:]
        hist_text = " | ".join(f'{h.get("role", "user")}: {str(h.get("text", ""))[:200]}' for h in hist) or "(none)"
    except (ValueError, AttributeError):
        hist_text = "(none)"

    lang_name = LANG_NAMES.get(language, "Kazakh")
    prompt = PROMPT.format(
        image_note=" The IMAGE is what the phone camera sees right now." if image_bytes else " There is no photo.",
        today=date.today().isoformat(), mode=mode,
        allergen_note=f"The person must avoid: {allergens}." if allergens else "",
        health_note=(f"The person's health conditions: {health}. " if health else "")
                    + (f"Current complaint: {symptom}." if symptom else ""),
        history=hist_text, lang_name=lang_name,
    )
    parts = [{"text": prompt}, {"inlineData": {"mimeType": mime, "data": base64.b64encode(audio_bytes).decode()}}]
    if image_bytes:
        parts.append({"inlineData": {"mimeType": "image/jpeg", "data": base64.b64encode(image_bytes).decode()}})

    try:
        d = await generate(parts)
    except GeminiError as e:
        return {"success": False, "action": "error", "heard": "",
                "result": ERRORS.get(language, ERRORS["kk"]).get(e.kind, ERRORS["kk"]["net"])}

    action = str(d.get("action") or "none")
    new_lang = d.get("language") if d.get("language") in LANG_NAMES else None
    speech = str(d.get("speech") or "").strip()
    try:
        conf = int(d.get("confidence"))
    except (TypeError, ValueError):
        conf = 70
    expired = d.get("expired") if isinstance(d.get("expired"), bool) else None
    allergens_found = [str(a) for a in (d.get("allergens") or []) if a]
    reply_lang = new_lang if action == "language" and new_lang else language
    warning = None
    if action == "answer":
        if expired:
            warning = EXPIRED.get(reply_lang, EXPIRED["kk"])
        elif allergens_found:
            warning = "⚠️ " + ", ".join(allergens_found)
        elif conf < 60:
            warning = LOW_CONFIDENCE.get(reply_lang, LOW_CONFIDENCE["kk"])

    # Қысқа команда («өнім», «дәрі», «жол»…) — режимге сенімді түрде ауысу
    heard_text = str(d.get("heard") or "")
    quick = quick_mode(heard_text)
    is_question = re.search(r"(?<!\w)(не|қанша|қандай|қайда|ма|ме|ба|бе|па|пе|ше|что|сколько|какой|какая|где|ли|what|how|which|where|ne|kaç|hangi|nerede|mı|mi|mu|mü)(?!\w)|\?", heard_text.lower())
    if quick and action not in ("sos", "language", "stop", "live") and len(heard_text.split()) <= 4 \
            and (action != "answer" or not is_question):
        action, d["mode"] = "mode", quick
        speech = ""

    result = {
        "success": True,
        "action": action,
        "heard": str(d.get("heard") or ""),
        "result": speech,
        "mode": "walk" if d.get("mode") == "bus" else (d.get("mode") if d.get("mode") in MODES else None),
        "target": d.get("target"),
        "language": new_lang,
        "confidence": conf if action == "answer" else None,
        "found": d.get("found") if isinstance(d.get("found"), bool) else None,
        "direction": d.get("direction") if d.get("direction") in ("left", "center", "right") else None,
        "expired": expired,
        "allergens": allergens_found,
        "warning": warning,
    }
    if speak and speech and action not in ("none", "stop"):
        text = f"{warning} {speech}" if warning else speech
        result["audio_base64"] = await synthesize_b64(text, reply_lang, speed)
    return result
