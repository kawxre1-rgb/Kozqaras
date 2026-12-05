import base64
from datetime import date

from services.gemini_service import GeminiError, generate, is_configured

LANG_NAMES = {"kk": "Kazakh", "ru": "Russian", "en": "English"}

# AI-ға әр режим бойынша нұсқаулар
INSTRUCTIONS = {
    "read_text": "Read all visible text, most important first (titles, product name, price, key numbers). Say numbers clearly.",
    "describe_scene": "Describe what is in front of the person: the main objects and where they are (left, centre, right; near or far), obstacles, steps, doors, and how many people are present without identifying anyone.",
    "find_object": 'The person is looking for: "{target}". Set "found" and "direction" (left, center or right in the frame). If found, say exactly where (left/centre/right, top/bottom, rough distance) so they can reach it. If not, say so and suggest where to point the camera.',
    "translate": "Read all visible text in the image and translate it into {lang_name}. First say in one short phrase what language the original is in, then give the translation. If there is no text, say so.",
    "walk": "The person is walking. Warn ONLY about what matters for safe walking: obstacles in the path, steps, stairs, holes, poles, doors, crossings, nearby cars or bikes, and where the clear path is (straight, left, right). If the path is clear, just say it is clear. Very brief.",
    "bus": "Read the public transport information: say the bus route number FIRST, then destination or route board text, and any bus stop name or street sign. If no bus is visible, say so.",
    "product": "This is a product (food, cosmetics, household item, medicine). Say: product name and brand, size or weight, price if a price tag is visible, the expiry or best-before date (today is {today}; set \"expired\" true if it has passed, false if not, null if not readable), and the main ingredients in a few words.{allergen_rule} If expired, start with a clear warning. Do not give medical advice.",
}

NOT_CONFIGURED = {
    "describe_scene": "Vision AI әлі қосылмаған. backend/.env файлына GEMINI_API_KEY қосу қажет.",
    "find_object": "Затты іздеу AI қызметі әлі қосылмаған. backend/.env файлына GEMINI_API_KEY қосу қажет.",
    "translate": "Аудару қызметі әлі қосылмаған. backend/.env файлына GEMINI_API_KEY қосу қажет.",
}

ERRORS = {
    "kk": {"limit": "Тегін лимит бітті. Бір минут күтіп, қайта көріңіз.", "key": "Gemini API кілті қате немесе қойылмаған.", "net": "AI серверіне қосылу мүмкін болмады."},
    "ru": {"limit": "Бесплатный лимит исчерпан. Подождите минуту.", "key": "Неверный или не задан ключ Gemini API.", "net": "Не удалось подключиться к AI-серверу."},
    "en": {"limit": "Free limit reached. Wait a minute and retry.", "key": "Gemini API key is wrong or missing.", "net": "Could not reach the AI server."},
}

LOW_CONFIDENCE = {"kk": "Жанар сенімді емес — нәтижені тексеріңіз.", "ru": "ИИ не уверен — проверьте результат.", "en": "The AI is not sure — please double-check."}
EXPIRED = {"kk": "Жарамдылық мерзімі өтіп кеткен!", "ru": "Срок годности истёк!", "en": "This product has expired!"}

JSON_FORMAT = ('Return ONLY this JSON: {"speech":string,"confidence":integer 0-100,"found":true|false|null,'
               '"direction":"left"|"center"|"right"|null,"expired":true|false|null,"allergens":[string]}')


def build_prompt(mode: str, language: str, target: str | None, allergens: str, live: bool) -> str:
    lang_name = LANG_NAMES.get(language, "Kazakh")
    allergen_rule = (f' The person must avoid: {allergens}. List any of these found in the ingredients in "allergens" and mention them first.'
                     if allergens else "")
    ins = INSTRUCTIONS[mode].format(target=target or "", lang_name=lang_name, today=date.today().isoformat(),
                                    allergen_rule=allergen_rule)
    if mode == "read_text" and allergens:
        ins += allergen_rule
    max_words = 25 if live else (90 if mode in ("translate", "read_text") else 60)
    return (f'You are "SeeForMe", a voice assistant for blind and low-vision people in Kazakhstan. {ins}\n'
            f"Answer in {lang_name} only. Short, simple spoken sentences, at most {max_words} words, no markdown, no lists.\n"
            "If the image is blurry, too dark or the important part is cut off, say so and give one concrete tip how to move the phone.\n"
            + JSON_FORMAT)


def _result(mode: str, language: str, target: str | None, data: dict) -> dict:
    conf = data.get("confidence")
    try:
        conf = int(conf)
    except (TypeError, ValueError):
        conf = 50
    allergens = [str(a) for a in (data.get("allergens") or []) if a]
    expired = data.get("expired") if isinstance(data.get("expired"), bool) else None
    warning = None
    if expired:
        warning = EXPIRED.get(language, EXPIRED["kk"])
    elif allergens:
        warning = "⚠️ " + ", ".join(allergens)
    elif conf < 60:
        warning = LOW_CONFIDENCE.get(language, LOW_CONFIDENCE["kk"])
    return {
        "success": True,
        "mode": mode,
        "result": str(data.get("speech") or "").strip(),
        "warning": warning,
        "language": language,
        "target": target,
        "confidence": conf,
        "found": data.get("found") if mode == "find_object" and isinstance(data.get("found"), bool) else None,
        "direction": data.get("direction") if data.get("direction") in ("left", "center", "right") else None,
        "expired": expired,
        "allergens": allergens,
    }


def error_result(mode: str, language: str, err: GeminiError, target: str | None = None) -> dict:
    return {
        "success": False,
        "mode": mode,
        "result": ERRORS.get(language, ERRORS["kk"]).get(err.kind, ERRORS["kk"]["net"]),
        "warning": str(err)[:200],
        "language": language,
        "target": target,
    }


async def analyze_image(
    image_bytes: bytes,
    mode: str,
    language: str = "kk",
    target: str | None = None,
    allergens: str = "",
    live: bool = False,
) -> dict:
    if not is_configured():
        return {
            "success": False,
            "mode": mode,
            "result": NOT_CONFIGURED.get(mode, "Бұл функция үшін backend/.env файлына GEMINI_API_KEY қосу қажет."),
            "warning": "Бұл — бастапқы MVP нұсқасы; нәтижені қауіпсіздікке қатысты шешімдерге қолданбаңыз.",
            "language": language,
            "target": target,
        }
    prompt = build_prompt(mode, language, target, allergens, live)
    try:
        data = await generate([
            {"text": prompt},
            {"inlineData": {"mimeType": "image/jpeg", "data": base64.b64encode(image_bytes).decode()}},
        ])
    except GeminiError as e:
        return error_result(mode, language, e, target)
    return _result(mode, language, target, data)


async def ask_about_image(image_bytes: bytes, question: str, language: str = "kk") -> dict:
    """Суретке қатысты сұрақ: «Бағасы қанша?», «Түсі қандай?»"""
    lang_name = LANG_NAMES.get(language, "Kazakh")
    prompt = (f'You are "SeeForMe", an assistant for blind people. The person asks about this photo: "{question}". '
              f"Answer in {lang_name}, at most 40 words, plain spoken sentences. " + JSON_FORMAT)
    try:
        data = await generate([
            {"text": prompt},
            {"inlineData": {"mimeType": "image/jpeg", "data": base64.b64encode(image_bytes).decode()}},
        ])
    except GeminiError as e:
        return error_result("ask", language, e)
    return _result("ask", language, None, data)
