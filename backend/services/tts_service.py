"""Мәтінді дауысқа айналдыру (MP3).

Қазақша табиғи дауыс үшін Microsoft Edge-тің нейрондық дауыстары қолданылады (edge-tts кітапханасы):
  kk-KZ-AigulNeural (әйел), kk-KZ-DauletNeural (ер).
Ескерту: edge-tts — Edge браузерінің ресми емес интерфейсі, хакатон прототипіне жарайды.
Өнімге шығарғанда сол дауыстарды Azure Speech ресми қызметі арқылы қолданыңыз.
Дауыс жасалмаса, None қайтарылады да, телефон өз дауысымен оқиды.
"""
import base64
import os

VOICES = {
    "kk": os.getenv("TTS_VOICE_KK", "kk-KZ-AigulNeural"),
    "ru": os.getenv("TTS_VOICE_RU", "ru-RU-SvetlanaNeural"),
    "en": os.getenv("TTS_VOICE_EN", "en-US-JennyNeural"),
    "tr": os.getenv("TTS_VOICE_TR", "tr-TR-EmelNeural"),
}


def _rate(speed: float) -> str:
    """speed: 1.0 — қалыпты, 0.7…1.6 → edge-tts форматы: '+20%'"""
    pct = round((max(0.5, min(2.0, speed)) - 1.0) * 100)
    return f"{pct:+d}%"


async def synthesize(text: str, language: str = "kk", speed: float = 1.0) -> bytes | None:
    if not text.strip() or os.getenv("TTS_DISABLED") == "1":
        return None
    try:
        import edge_tts
        communicate = edge_tts.Communicate(text, VOICES.get(language, VOICES["kk"]), rate=_rate(speed))
        audio = bytearray()
        async for chunk in communicate.stream():
            if chunk.get("type") == "audio":
                audio.extend(chunk["data"])
        return bytes(audio) or None
    except Exception:
        return None


async def synthesize_b64(text: str, language: str = "kk", speed: float = 1.0) -> str | None:
    audio = await synthesize(text, language, speed)
    return base64.b64encode(audio).decode() if audio else None
