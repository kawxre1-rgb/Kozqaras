"""Google Gemini API (тегін деңгей) — суретті және дауысты талдау.

Кілт backend/.env файлында: GEMINI_API_KEY=...
Бірнеше кілт (әр түрлі Google аккаунттан) үтір арқылы: GEMINI_API_KEYS=кілт1,кілт2,кілт3
Модель автоматты таңдалады: қолжетімді Flash модельдер. Лимит (429) біткенде алдымен
келесі модельге, сосын келесі кілтке ауысады — әр модельдің және әр жобаның өз лимиті бар.
"""
import asyncio
import json
import os
import re
import time

import httpx
from dotenv import load_dotenv

load_dotenv()

BASE = "https://generativelanguage.googleapis.com/v1beta"
_models: list[str] | None = None


def _valid(key: str) -> bool:
    return bool(key) and "your" not in key.lower() and "..." not in key


def api_keys() -> list[str]:
    raw = os.getenv("GEMINI_API_KEYS", "") + "," + os.getenv("GEMINI_API_KEY", "")
    keys: list[str] = []
    for k in raw.split(","):
        k = k.strip()
        if _valid(k) and k not in keys:
            keys.append(k)
    return keys


def api_key() -> str:
    keys = api_keys()
    return keys[0] if keys else ""


def is_configured() -> bool:
    return bool(api_keys())


def key_count() -> int:
    return len(api_keys())


# (кілт, модель) → лимит біткен уақыт: қайта-қайта сынап уақыт жоғалтпау үшін
_exhausted: dict[tuple[str, str], float] = {}
_COOLDOWN = 60.0  # секунд; минуттық лимит осы уақытта жаңарады


class GeminiError(Exception):
    def __init__(self, message: str, kind: str = "net"):
        super().__init__(message)
        self.kind = kind  # limit | key | net | busy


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
    data: dict = {}
    for key in api_keys():  # бірінші кілт жарамсыз болса, келесісімен сынаймыз
        r = await client.get(f"{BASE}/models", params={"key": key, "pageSize": 200})
        data = r.json()
        if "error" not in data:
            break
    if "error" in data:
        raise GeminiError(data["error"].get("message", "API key error"), "key")
    names = [m["name"].split("/")[-1] for m in data.get("models", [])
             if "generateContent" in m.get("supportedGenerationMethods", [])]
    bad = re.compile(r"(tts|image|live|audio|embed|veo|imagen|robotics|computer|native)", re.I)
    flash = sorted([n for n in names if "flash" in n and not bad.search(n)], key=_score, reverse=True)
    _models = flash[:6] or ["gemini-flash-latest"]
    return _models


def _parse(text: str) -> dict:
    m = re.search(r"\{[\s\S]*\}", text or "")
    if not m:
        return {"speech": (text or "").strip()}
    try:
        return json.loads(m.group(0))
    except json.JSONDecodeError:
        return {"speech": text.strip()}


async def _generate_gemini(parts: list[dict]) -> dict:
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
        bad_keys: set[str] = set()
        # Google серверлері бос болмаса (503 «high demand») — 2 рет қайталаймыз, арасында күтеміз
        from services import fallback_service
        rounds = 1 if fallback_service.is_configured() else 3
        for round_no in range(rounds):
            attempts = [(k, m) for k in api_keys() for m in models if k not in bad_keys]
            # лимиті немесе жүктемесі жақында біткендерді соңына қоямыз
            now = time.time()
            attempts.sort(key=lambda km: _exhausted.get(km, 0) > now - _COOLDOWN)
            only_busy = True
            for key, name in attempts:
                if key in bad_keys:
                    continue
                try:
                    r = await client.post(f"{BASE}/models/{name}:generateContent", params={"key": key}, json=body)
                except httpx.TimeoutException:
                    last = GeminiError("timeout", "busy")
                    continue  # бұл модель баяу — келесісін сынаймыз
                except httpx.HTTPError as e:
                    raise GeminiError(str(e), "net") from e
                if r.status_code == 200:
                    data = r.json()
                    cand = (data.get("candidates") or [{}])[0]
                    text = "".join(p.get("text", "") for p in cand.get("content", {}).get("parts", []))
                    return _parse(text)
                try:
                    msg = r.json().get("error", {}).get("message", r.text)
                except ValueError:
                    msg = r.text
                if r.status_code in (500, 502, 503, 504):
                    # модель уақытша бос емес — келесі модельге / кілтке ауысамыз
                    last = GeminiError(msg, "busy")
                    _exhausted[(key, name)] = time.time() - _COOLDOWN + 20  # 20 секундқа соңына
                    continue
                only_busy = False
                last = GeminiError(msg, "limit" if r.status_code == 429 else "key" if r.status_code in (400, 401, 403) else "net")
                if r.status_code == 429:
                    _exhausted[(key, name)] = time.time()
                elif r.status_code in (400, 401, 403) and re.search(r"API key|API_KEY|credential|UNAUTHENTICATED|expired", msg, re.I):
                    bad_keys.add(key)  # бұл кілт жарамсыз — келесі кілтке ауысамыз
                elif r.status_code not in (403, 404):
                    raise last  # басқа қате — келесі нұсқаны сынаудың мәні жоқ
            if not (only_busy and last and last.kind == "busy") or round_no == rounds - 1:
                break
            await asyncio.sleep(2 + 2 * round_no)  # Google жүктемесі азайғанша аз күтеміз
    raise last or GeminiError("Unknown error")


async def generate(parts: list[dict]) -> dict:
    """Алдымен Gemini (барлық кілт пен модель). Сәтсіз болса және GROQ_API_KEY бар болса — Groq."""
    from services import fallback_service
    try:
        if not is_configured():
            raise GeminiError("GEMINI_API_KEY is not set", "key")
        return await _generate_gemini(parts)
    except GeminiError as e:
        if not fallback_service.is_configured():
            raise
        try:
            return await fallback_service.generate(parts)
        except Exception:
            raise e  # Groq да істемесе — Gemini қатесін көрсетеміз
