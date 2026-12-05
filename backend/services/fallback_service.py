"""Запасной AI: Gemini перегружен (503) немесе лимиті біткенде қолданылады.

Кез келгенін (немесе бірнешеуін) backend/.env файлына жазыңыз — ретімен сыналады:
    GITHUB_TOKEN=github_pat_...      # GitHub Models (тегін, карта керек емес; models:read рұқсаты)
    GROQ_API_KEY=gsk_...             # Groq (тегін; дауысты да түсінеді — Whisper)
    OPENROUTER_API_KEY=sk-or-...     # OpenRouter (тегін модельдер, күніне ~50 сұраныс)
Ескерту: дауысты мәтінге айналдыру тек Groq-та бар. Groq болмаса, дауыстық көмекші тек Gemini арқылы істейді.
"""
import base64
import json
import os
import re

import httpx
from dotenv import load_dotenv

load_dotenv()


class FallbackError(Exception):
    pass


def _env(name: str) -> str:
    v = os.getenv(name, "").strip()
    return v if v and "your" not in v.lower() else ""


# Әр провайдер: (атауы, кілт айнымалысы, chat URL, модельдер тізімі, қосымша тақырыптар)
def providers() -> list[dict]:
    out = []
    if _env("GITHUB_TOKEN"):
        models = [m for m in [_env("GITHUB_MODEL"), "openai/gpt-4.1-mini", "openai/gpt-4o-mini", "openai/gpt-4.1"] if m]
        out.append({"name": "github", "key": _env("GITHUB_TOKEN"), "url": "https://models.github.ai/inference/chat/completions",
                    "models": models, "headers": {"Accept": "application/vnd.github+json"}})
    if _env("GROQ_API_KEY"):
        models = [m for m in [_env("GROQ_VISION_MODEL"), "qwen/qwen3.8-27b", "meta-models/muse-spark-open", "qwen/qwen3.6-27b",
                              "meta-llama/llama-4-maverick-17b-128e-instruct", "meta-llama/llama-4-scout-17b-16e-instruct"] if m]
        out.append({"name": "groq", "key": _env("GROQ_API_KEY"), "url": "https://api.groq.com/openai/v1/chat/completions",
                    "models": models, "headers": {}})
    if _env("OPENROUTER_API_KEY"):
        models = [m for m in [_env("OPENROUTER_MODEL"), "openrouter/free"] if m]
        out.append({"name": "openrouter", "key": _env("OPENROUTER_API_KEY"), "url": "https://openrouter.ai/api/v1/chat/completions",
                    "models": models, "headers": {"HTTP-Referer": "https://kozqaras.local", "X-Title": "Kozqaras"}})
    return out


def is_configured() -> bool:
    return bool(providers())


def names() -> list[str]:
    return [p["name"] for p in providers()]


async def _transcribe(client: httpx.AsyncClient, audio_b64: str, mime: str) -> str:
    """Дауысты мәтінге айналдыру (тек Groq Whisper)."""
    key = _env("GROQ_API_KEY")
    if not key:
        raise FallbackError("no speech-to-text fallback (add GROQ_API_KEY)")
    ext = {"audio/webm": "webm", "audio/ogg": "ogg", "audio/wav": "wav", "audio/mpeg": "mp3"}.get(mime, "m4a")
    data = base64.b64decode(audio_b64)
    for model in ["whisper-large-v3-turbo", "whisper-large-v3"]:
        r = await client.post("https://api.groq.com/openai/v1/audio/transcriptions", headers={"Authorization": f"Bearer {key}"},
                              files={"file": (f"speech.{ext}", data, mime)}, data={"model": model, "response_format": "json"})
        if r.status_code == 200:
            return (r.json().get("text") or "").strip()
    raise FallbackError(f"transcription failed: {r.status_code}")


def _parse(text: str) -> dict:
    text = re.sub(r"<think>[\s\S]*?</think>", "", text or "").strip()  # «ойлану» бөлігін алып тастаймыз
    m = re.search(r"\{[\s\S]*\}", text)
    if not m:
        return {"speech": text}
    try:
        return json.loads(m.group(0))
    except json.JSONDecodeError:
        return {"speech": text}


async def generate(parts: list[dict]) -> dict:
    """Gemini форматындағы parts → запасной провайдер → JSON жауап (dict)."""
    provs = providers()
    if not provs:
        raise FallbackError("no fallback configured")
    async with httpx.AsyncClient(timeout=45) as client:
        texts, images, transcript = [], [], None
        for p in parts:
            if "text" in p:
                texts.append(p["text"])
            elif "inlineData" in p:
                mime = p["inlineData"].get("mimeType", "")
                if mime.startswith("image/"):
                    images.append(f"data:{mime};base64,{p['inlineData']['data']}")
                elif mime.startswith("audio/"):
                    transcript = await _transcribe(client, p["inlineData"]["data"], mime)
        prompt = "\n".join(texts)
        if transcript is not None:
            prompt += f'\n\nThe AUDIO has already been transcribed for you. The person said: "{transcript}". Use this as the audio and put it in "heard".'
        prompt += "\nReply with the JSON object only, no other text."
        content = [{"type": "text", "text": prompt}] + [{"type": "image_url", "image_url": {"url": u}} for u in images[:1]]
        last = ""
        for prov in provs:
            for model in prov["models"]:
                try:
                    r = await client.post(prov["url"], headers={"Authorization": f"Bearer {prov['key']}", **prov["headers"]}, json={
                        "model": model, "messages": [{"role": "user", "content": content}], "temperature": 0.2, "max_tokens": 600})
                except httpx.HTTPError as e:
                    last = f"{prov['name']}: {e}"
                    break  # бұл провайдерге қосылу мүмкін емес — келесісіне
                if r.status_code == 200:
                    try:
                        out = r.json()["choices"][0]["message"].get("content") or ""
                    except (ValueError, KeyError, IndexError):
                        last = f"{prov['name']}/{model}: bad response"
                        continue
                    data = _parse(out)
                    if transcript and not data.get("heard"):
                        data["heard"] = transcript
                    data["_provider"] = prov["name"]
                    return data
                last = f"{prov['name']}/{model}: {r.status_code} {r.text[:150]}"
                if r.status_code in (401, 403):
                    break  # кілт жарамсыз — келесі провайдер
        raise FallbackError(last or "fallback failed")
