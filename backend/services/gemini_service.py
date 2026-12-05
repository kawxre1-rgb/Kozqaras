"""Google Gemini API (тегін деңгей) — суретті және дауысты талдау.

Кілт backend/.env файлында: GEMINI_API_KEY=...
Модель автоматты таңдалады: қолжетімді ең жаңа Flash модель. Лимит біткенде келесі модельге ауысады.
"""
import json
import os
import re

import httpx
from dotenv import load_dotenv

load_dotenv()

BASE = "https://generativelanguage.googleapis.com/v1beta"
_models: list[str] | None = None


def api_key() -> str:
    return os.getenv("GEMINI_API_KEY", "").strip()


def is_configured() -> bool:
    key = api_key()
    return bool(key) and "your" not in key.lower() and "..." not in key


class GeminiError(Exception):
    def __init__(self, message: str, kind: str = "net"):
        super().__init__(message)
        self.kind = kind  # limit | key | net


def _score(name: str) -> float:
    m = re.search(r"gemini-(\d+(?:\.\d+)?)", name)
    v = float(m.group(1)) if m else 0
    return v * 10 + (5 if "latest" in name else 0) - (3 if "preview" in name or "exp" in name else 0) - (2 if "lite" in name else 0)


async def _vision_models(client: httpx.AsyncClient) -> list[str]:
    global _models
    if _models:
        return _models
    forced = os.getenv("GEMINI_MODEL", "").strip()
    if forced:
        _models = [forced]
        return _models
    r = await client.get(f"{BASE}/models", params={"key": api_key(), "pageSize": 200})
    data = r.json()
    if "error" in data:
        raise GeminiError(data["error"].get("message", "API key error"), "key")
    names = [m["name"].split("/")[-1] for m in data.get("models", [])
             if "generateContent" in m.get("supportedGenerationMethods", [])]
    bad = re.compile(r"(tts|image|live|audio|embed|veo|imagen|robotics|computer|native)", re.I)
    flash = sorted([n for n in names if "flash" in n and not bad.search(n)], key=_score, reverse=True)
    _models = flash[:4] or ["gemini-flash-latest"]
    return _models


def _parse(text: str) -> dict:
    m = re.search(r"\{[\s\S]*\}", text or "")
    if not m:
        return {"speech": (text or "").strip()}
    try:
        return json.loads(m.group(0))
    except json.JSONDecodeError:
        return {"speech": text.strip()}


async def generate(parts: list[dict]) -> dict:
    """parts: [{"text": ...}, {"inlineData": {"mimeType": ..., "data": base64}}] → JSON жауап (dict)."""
    if not is_configured():
        raise GeminiError("GEMINI_API_KEY is not set", "key")
    body = {
        "contents": [{"role": "user", "parts": parts}],
        "generationConfig": {"responseMimeType": "application/json", "temperature": 0.2},
    }
    last: GeminiError | None = None
    async with httpx.AsyncClient(timeout=60) as client:
        try:
            models = await _vision_models(client)
        except httpx.HTTPError as e:
            raise GeminiError(str(e), "net") from e
        for name in models:
            try:
                r = await client.post(f"{BASE}/models/{name}:generateContent", params={"key": api_key()}, json=body)
            except httpx.HTTPError as e:
                raise GeminiError(str(e), "net") from e
            if r.status_code == 200:
                data = r.json()
                text = "".join(p.get("text", "") for p in data["candidates"][0]["content"].get("parts", []))
                return _parse(text)
            msg = r.json().get("error", {}).get("message", r.text) if r.headers.get("content-type", "").startswith("application/json") else r.text
            last = GeminiError(msg, "limit" if r.status_code == 429 else "key" if r.status_code in (400, 401, 403) else "net")
            if r.status_code not in (429, 403, 404):
                break  # басқа қате — келесі модельді сынаудың мәні жоқ
    raise last or GeminiError("Unknown error")
