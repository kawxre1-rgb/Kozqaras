"""Мәтінді дауысқа айналдыру (MP3).

Қазақша табиғи дауыс үшін Microsoft Edge-тің нейрондық дауыстары қолданылады (edge-tts кітапханасы):
  kk-KZ-AigulNeural (әйел), kk-KZ-DauletNeural (ер).
Ескерту: edge-tts — Edge браузерінің ресми емес интерфейсі, хакатон прототипіне жарайды.
Өнімге шығарғанда сол дауыстарды Azure Speech ресми қызметі арқылы қолданыңыз.
Дауыс жасалмаса, None қайтарылады да, телефон өз дауысымен оқиды.
"""
import base64
import contextvars
import os

# Әр сұраныстың дауыс түрі: "f" — әйел, "m" — ер (браузер X-Voice тақырыбымен жібереді)
voice_gender: contextvars.ContextVar[str] = contextvars.ContextVar("voice_gender", default="f")

VOICES = {
    "kk": os.getenv("TTS_VOICE_KK", "kk-KZ-AigulNeural"),
    "ru": os.getenv("TTS_VOICE_RU", "ru-RU-SvetlanaNeural"),
    "en": os.getenv("TTS_VOICE_EN", "en-US-JennyNeural"),
    "tr": os.getenv("TTS_VOICE_TR", "tr-TR-EmelNeural"),
}

MALE_VOICES = {
    "kk": os.getenv("TTS_VOICE_KK_MALE", "kk-KZ-DauletNeural"),
    "ru": os.getenv("TTS_VOICE_RU_MALE", "ru-RU-DmitryNeural"),
    "en": os.getenv("TTS_VOICE_EN_MALE", "en-US-GuyNeural"),
    "tr": os.getenv("TTS_VOICE_TR_MALE", "tr-TR-AhmetNeural"),
}


# ---------- ISSAI (Назарбаев Университеті) қазақ дауысы — офлайн, Piper арқылы ----------
# Орнату:  pip install piper-tts   және   python download_issai.py   (модель ~128 МБ, бір рет)
ISSAI_MODEL = os.getenv("ISSAI_MODEL", os.path.join(os.path.dirname(os.path.dirname(__file__)), "models", "kk_KZ-issai-high.onnx"))
ISSAI_SPEAKER = int(os.getenv("ISSAI_SPEAKER", "0"))
_issai_voice = None
_issai_error = None


def issai_status() -> str:
    """ready | no_model | no_piper"""
    if not os.path.exists(ISSAI_MODEL):
        return "no_model"
    try:
        try:
            import piper_tts  # noqa: F401
        except ImportError:
            import piper  # noqa: F401
    except ImportError:
        return "no_piper"
    return "ready"


def _issai_sync(text: str, speed: float) -> bytes | None:
    global _issai_voice, _issai_error
    import io
    import wave
    try:
        try:
            from piper_tts import PiperVoice, SynthesisConfig
        except ImportError:
            from piper import PiperVoice, SynthesisConfig
        if _issai_voice is None:
            _issai_voice = PiperVoice.load(ISSAI_MODEL)
        cfg = SynthesisConfig(speaker_id=ISSAI_SPEAKER, length_scale=1.0 / max(0.5, min(2.0, speed)))
        buf = io.BytesIO()
        with wave.open(buf, "wb") as wav:
            _issai_voice.synthesize_wav(text, wav, syn_config=cfg)
        return buf.getvalue() or None
    except Exception as e:  # модель жоқ, piper жоқ т.б. — Айгүлге ауысамыз
        _issai_error = repr(e)
        return None


def _rate(speed: float) -> str:
    """speed: 1.0 — қалыпты, 0.7…1.6 → edge-tts форматы: '+20%'"""
    pct = round((max(0.5, min(2.0, speed)) - 1.0) * 100)
    return f"{pct:+d}%"


async def synthesize(text: str, language: str = "kk", speed: float = 1.0) -> bytes | None:
    if not text.strip() or os.getenv("TTS_DISABLED") == "1":
        return None
    if voice_gender.get() == "issai" and language == "kk" and issai_status() == "ready":
        import asyncio
        audio = await asyncio.to_thread(_issai_sync, text, speed)
        if audio:
            return audio
    try:
        import edge_tts
        table = MALE_VOICES if voice_gender.get() == "m" else VOICES  # ISSAI тек қазақша; басқа тілде — әйел дауысы
        communicate = edge_tts.Communicate(text, table.get(language, table["kk"]), rate=_rate(speed))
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
