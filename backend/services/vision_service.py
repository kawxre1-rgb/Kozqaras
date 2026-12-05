import base64
from datetime import date

from services.gemini_service import GeminiError, generate
from services.gemini_service import is_configured as _gemini_ok
from services import fallback_service


def is_configured() -> bool:
    return _gemini_ok() or fallback_service.is_configured()

LANG_NAMES = {"kk": "Kazakh", "ru": "Russian", "en": "English", "tr": "Turkish"}

# AI-ға әр режим бойынша нұсқаулар
INSTRUCTIONS = {
    "read_text": "Read all visible text, most important first (titles, product name, price, key numbers). Say numbers clearly.",
    "describe_scene": "Describe what is in front of the person: the main objects and where they are (left, centre, right; near or far), obstacles, steps, doors, and how many people are present without identifying anyone.",
    "find_object": 'The person is looking for: "{target}". Set "found" and "direction" (left, center or right in the frame). If found, say exactly where (left/centre/right, top/bottom, rough distance) so they can reach it. If not, say so and suggest where to point the camera.',
    "translate": "Read all visible text in the image and translate it into {lang_name}. First say in one short phrase what language the original is in, then give the translation. If there is no text, say so.",
    "walk": ("The person is walking or waiting at a stop. First warn about what matters for safe walking: obstacles in the path, "
             "steps, stairs, holes, poles, doors, crossings, the traffic light colour, nearby cars or bikes, and where the clear path is "
             "(straight, left, right). Then, if vehicles are visible (bus, minibus, trolleybus, tram, taxi, car), describe the nearest or most "
             "relevant ones (at most 3) in \"vehicles\": type, brand/model, colour, licence plate exactly as readable, and for public "
             "transport the route number and the destination / route board text; set its side (left, center, right) and, if you can tell, "
             "whether it is moving or stopped. Never guess a plate or route number you cannot read - use null.{vehicle_rule} "
             "If the path is clear and there are no vehicles, just say it is clear."),
    "bus": "Read the public transport information: say the bus route number FIRST, then destination or route board text, and any bus stop name or street sign. If no bus is visible, say so.",
    "product": ("This is a product (food, drink, cosmetics, household item or medicine). Read the packaging and any price tag carefully. "
                "Fill the \"product\" object: name (product name), brand, size (weight or volume), price (with currency, only if a price tag "
                "is visible), expiry (the expiry / best-before date exactly as printed, or calculated from production date + shelf life), "
                "ingredients (main ingredients, shortened, translated into {lang_name}). Use null for anything not visible - never invent. "
                "Today is {today}: set \"expired\" true if the date has passed, false if not, null if not readable.{allergen_rule}\n"
                "\"speech\" must follow this order: 1) any danger first (expired, or forbidden ingredient found); 2) name and brand; "
                "3) size; 4) price; 5) expiry date; 6) main ingredients briefly; 7) the allergen verdict. "
                "If the price, date or ingredients are not visible, say which one and how to turn the package (for example: show the back side). "
                "Do not give medical advice."),
    "medicine": ("This is a medicine (box, blister, bottle or leaflet). You are NOT a doctor: only report what is PRINTED on the package. "
                 "Fill the \"medicine\" object: name (trade name), active (active substance and strength, e.g. ibuprofen 200 mg), "
                 "form (tablets, syrup, drops...), purpose (what the package says it is for, shortened, in {lang_name}), "
                 "dosage (the dosage exactly as printed for adults, or null; never invent or calculate a dose), "
                 "expiry (as printed), prescription (true if the package says prescription only / по рецепту / Rx, false if it says "
                 "without prescription, null if unknown). Use null for anything not visible - never guess. "
                 "Today is {today}: set \"expired\".{health_rule}\n"
                 "\"speech\" order: 1) dangers first (expired; conflict with the person's conditions or allergies as printed on the package); "
                 "2) name and active substance; 3) what it is for according to the package; 4) whether the package mentions the person's "
                 "current complaint; 5) expiry date; 6) dosage only if printed. Never say \"take it\" or \"you can take it\": say what the "
                 "package says and always end with a short advice to check with a pharmacist or doctor before taking. "
                 "If text is not readable, say which side of the box to show."),
}

NOT_CONFIGURED = {
    "describe_scene": "Vision AI әлі қосылмаған. backend/.env файлына GEMINI_API_KEY қосу қажет.",
    "find_object": "Затты іздеу AI қызметі әлі қосылмаған. backend/.env файлына GEMINI_API_KEY қосу қажет.",
    "translate": "Аудару қызметі әлі қосылмаған. backend/.env файлына GEMINI_API_KEY қосу қажет.",
}

ERRORS = {
    "kk": {"busy": "Google AI қазір шамадан тыс жүктелген. Бірнеше секундтан кейін қайта көріңіз.", "limit": "Тегін лимит бітті. Бір минут күтіп, қайта көріңіз.", "key": "Gemini API кілті қате немесе қойылмаған.", "net": "AI серверіне қосылу мүмкін болмады."},
    "ru": {"busy": "Google AI сейчас перегружен. Попробуйте через несколько секунд.", "limit": "Бесплатный лимит исчерпан. Подождите минуту.", "key": "Неверный или не задан ключ Gemini API.", "net": "Не удалось подключиться к AI-серверу."},
    "tr": {"busy": "Google AI şu anda çok yoğun. Birkaç saniye sonra tekrar deneyin.", "limit": "Ücretsiz limit doldu. Bir dakika bekleyip tekrar deneyin.", "key": "Gemini API anahtarı yanlış veya eksik.", "net": "AI sunucusuna bağlanılamadı."},
    "en": {"busy": "Google AI is busy right now. Try again in a few seconds.", "limit": "Free limit reached. Wait a minute and retry.", "key": "Gemini API key is wrong or missing.", "net": "Could not reach the AI server."},
}

LOW_CONFIDENCE = {"kk": "Жанар сенімді емес — нәтижені тексеріңіз.", "ru": "ИИ не уверен — проверьте результат.", "tr": "AI emin değil — lütfen sonucu kontrol edin.", "en": "The AI is not sure — please double-check."}
EXPIRED = {"kk": "Жарамдылық мерзімі өтіп кеткен!", "ru": "Срок годности истёк!", "en": "This product has expired!", "tr": "Son kullanma tarihi geçmiş!"}

WALK_JSON = ('Return ONLY this JSON: {"speech":string,"confidence":integer 0-100,"match":true|false|null,'
             '"vehicles":[{"type":string,"brand":string|null,"color":string|null,"plate":string|null,"route":string|null,'
             '"destination":string|null,"direction":"left"|"center"|"right"|null,"moving":true|false|null}]}')

MATCH = {"kk": "Сіз күткен көлік келді!", "ru": "Ваш транспорт приехал!", "en": "Your vehicle is here!", "tr": "Beklediğiniz araç geldi!"}

MEDICINE_JSON = ('Return ONLY this JSON: {"speech":string,"confidence":integer 0-100,"expired":true|false|null,'
                 '"allergens":[string],"medicine":{"name":string|null,"active":string|null,"form":string|null,"purpose":string|null,'
                 '"dosage":string|null,"expiry":string|null,"prescription":true|false|null,'
                 '"symptom_match":"yes"|"no"|"unknown"|null,"conflicts":[string]}}')

DISCLAIMER = {"kk": "Қабылдамас бұрын фармацевтпен немесе дәрігермен кеңесіңіз.",
              "ru": "Перед приёмом посоветуйтесь с фармацевтом или врачом.",
              "en": "Check with a pharmacist or doctor before taking it.",
              "tr": "Kullanmadan önce eczacıya veya doktora danışın."}
MED_WARN = {"kk": "Сіздің жағдайыңызға қайшы келуі мүмкін:", "ru": "Может не подходить вам:", "en": "May not suit you:", "tr": "Size uygun olmayabilir:"}

PRODUCT_JSON = ('Return ONLY this JSON: {"speech":string,"confidence":integer 0-100,"expired":true|false|null,'
                '"allergens":[string],"allergens_checked":true|false,"product":{"name":string|null,"brand":string|null,'
                '"size":string|null,"price":string|null,"expiry":string|null,"ingredients":string|null}}')

JSON_FORMAT = ('Return ONLY this JSON: {"speech":string,"confidence":integer 0-100,"found":true|false|null,'
               '"direction":"left"|"center"|"right"|null,"expired":true|false|null,"allergens":[string]}')


def build_prompt(mode: str, language: str, target: str | None, allergens: str, live: bool,
                 health: str = "", symptom: str = "") -> str:
    lang_name = LANG_NAMES.get(language, "Kazakh")
    allergen_rule = (f' The person must avoid: {allergens}. Check the ingredients for each of them in any language '
                     '(Kazakh, Russian, English), including derived ingredients and "may contain traces" warnings '
                     '(for example milk: молоко, лактоза, сыворотка, казеин, сливки; nuts: орех, фундук, миндаль, арахис; '
                     'gluten: пшеница, мука, глютен). Put every one found into "allergens" (using the person\'s words). '
                     'Set "allergens_checked" true only if the ingredient list was readable. In speech clearly say which forbidden '
                     'items were found, or that none of them were found, or that the ingredients could not be read.'
                     if allergens else "")
    health_rule = ""
    if health:
        health_rule += (f' The person has these conditions: {health}. Compare them with the contraindications / warnings printed on the '
                        'package or leaflet (in any language) and put every conflict in "conflicts" in short words.')
    if allergens:
        health_rule += f' The person is allergic to / must avoid: {allergens}. Put any of these found in the ingredients into "allergens".'
    if symptom:
        health_rule += (f' The person currently complains of: {symptom}. Set "symptom_match" to "yes" if the package says it is for this, '
                        '"no" if it is clearly for something else, "unknown" if it is not printed.')
    else:
        health_rule += ' Set "symptom_match" to null.'
    if not health:
        health_rule += ' If no conditions are given, "conflicts" is [].'
    vehicle_rule = ""
    if mode == "walk" and target:
        vehicle_rule = (f' The person is waiting for this vehicle: "{target}" (a route number, or a plate / colour / brand). '
                        'Set "match" true if a visible vehicle matches it, false if vehicles are visible but none matches, '
                        'null if there is no vehicle. If it matches, START the speech with that, e.g. "Your bus 37 is here, on the left, '
                        'the doors are open". If it does not match, say briefly which vehicle it is instead.')
    elif mode == "walk":
        vehicle_rule = ' Set "match" to null.'
    ins = INSTRUCTIONS[mode].format(target=target or "", lang_name=lang_name, today=date.today().isoformat(),
                                    allergen_rule=allergen_rule, health_rule=health_rule, vehicle_rule=vehicle_rule)
    if mode == "read_text" and allergens:
        ins += allergen_rule
    max_words = (35 if mode == "walk" else 25) if live else (90 if mode in ("translate", "read_text", "product", "medicine") else 60)
    return (f'You are "Kozqaras", a voice assistant for blind and low-vision people in Kazakhstan. {ins}\n'
            f"Answer in {lang_name} only. Short, simple spoken sentences, at most {max_words} words, no markdown, no lists.\n"
            "If the image is blurry, too dark or the important part is cut off, say so and give one concrete tip how to move the phone.\n"
            + (PRODUCT_JSON if mode == "product" else MEDICINE_JSON if mode == "medicine"
               else WALK_JSON if mode == "walk" else JSON_FORMAT))


def _clean(v):
    if v is None:
        return None
    v = str(v).strip()
    return v if v and v.lower() not in ("null", "none", "n/a", "-", "unknown") else None


def _product(data: dict, allergens_found: list, user_allergens: str) -> dict:
    p = data.get("product") if isinstance(data.get("product"), dict) else {}
    checked = data.get("allergens_checked", p.get("allergens_checked"))
    if not user_allergens.strip():
        status = "not_set"
    elif allergens_found:
        status = "found"
    elif checked is True:
        status = "none"
    else:
        status = "unknown"
    return {k: _clean(p.get(k)) for k in ("name", "brand", "size", "price", "expiry", "ingredients")} | {
        "allergen_status": status, "watch": user_allergens.strip() or None}


def _vehicles(data: dict) -> list:
    out = []
    for v in (data.get("vehicles") or [])[:4]:
        if not isinstance(v, dict):
            continue
        item = {k: _clean(v.get(k)) for k in ("type", "brand", "color", "plate", "route", "destination")}
        item["direction"] = v.get("direction") if v.get("direction") in ("left", "center", "right") else None
        item["moving"] = v.get("moving") if isinstance(v.get("moving"), bool) else None
        if any(item[k] for k in ("type", "brand", "plate", "route")):
            out.append(item)
    return out


def _medicine(data: dict, health: str, symptom: str) -> dict:
    m = data.get("medicine") if isinstance(data.get("medicine"), dict) else {}
    sm = m.get("symptom_match") if m.get("symptom_match") in ("yes", "no", "unknown") else None
    conflicts = [str(c) for c in (m.get("conflicts") or []) if c and str(c).strip()] if health.strip() else []
    rx = m.get("prescription") if isinstance(m.get("prescription"), bool) else None
    return {k: _clean(m.get(k)) for k in ("name", "active", "form", "purpose", "dosage", "expiry")} | {
        "prescription": rx, "symptom_match": sm if symptom.strip() else None, "symptom": symptom.strip() or None,
        "conflicts": conflicts, "health": health.strip() or None}


def _result(mode: str, language: str, target: str | None, data: dict, user_allergens: str = "",
            health: str = "", symptom: str = "") -> dict:
    conf = data.get("confidence")
    try:
        conf = int(conf)
    except (TypeError, ValueError):
        conf = 50
    allergens = [str(a) for a in (data.get("allergens") or []) if a]
    expired = data.get("expired") if isinstance(data.get("expired"), bool) else None
    warning = None
    if expired and allergens:
        warning = EXPIRED.get(language, EXPIRED["kk"]) + " ⚠️ " + ", ".join(allergens)
    elif expired:
        warning = EXPIRED.get(language, EXPIRED["kk"])
    elif allergens:
        warning = "⚠️ " + ", ".join(allergens)
    elif conf < 60:
        warning = LOW_CONFIDENCE.get(language, LOW_CONFIDENCE["kk"])
    med = _medicine(data, health, symptom) if mode == "medicine" else None
    match = data.get("match") if mode == "walk" and target and isinstance(data.get("match"), bool) else None
    speech = str(data.get("speech") or "").strip()
    if med is not None:
        if med["conflicts"]:
            w = MED_WARN.get(language, MED_WARN["kk"]) + " " + ", ".join(med["conflicts"])
            warning = f"{warning} {w}" if warning and warning != LOW_CONFIDENCE.get(language) else w
        disc = DISCLAIMER.get(language, DISCLAIMER["kk"])
        tail = speech.lower()[-200:]
        if speech and not any(w in tail for w in ("фармацевт", "дәрігер", "врач", "doctor", "pharmacist", "doktor", "eczacı")):
            speech = f"{speech} {disc}"
    return {
        "success": True,
        "mode": mode,
        "result": speech,
        "warning": warning,
        "language": language,
        "target": target,
        "confidence": conf,
        "found": data.get("found") if mode == "find_object" and isinstance(data.get("found"), bool) else None,
        "direction": data.get("direction") if data.get("direction") in ("left", "center", "right") else None,
        "expired": expired,
        "allergens": allergens,
        "product": _product(data, allergens, user_allergens) if mode == "product" else None,
        "medicine": med,
        "vehicles": _vehicles(data) if mode == "walk" else None,
        "match": match,
        "match_text": MATCH.get(language, MATCH["kk"]) if match else None,
    }


def error_result(mode: str, language: str, err: GeminiError, target: str | None = None) -> dict:
    return {
        "success": False,
        "mode": mode,
        "result": ERRORS.get(language, ERRORS["kk"]).get(err.kind, ERRORS["kk"]["net"]),
        "warning": None,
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
    health: str = "",
    symptom: str = "",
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
    prompt = build_prompt(mode, language, target, allergens, live, health, symptom)
    try:
        data = await generate([
            {"text": prompt},
            {"inlineData": {"mimeType": "image/jpeg", "data": base64.b64encode(image_bytes).decode()}},
        ])
    except GeminiError as e:
        return error_result(mode, language, e, target)
    return _result(mode, language, target, data, allergens, health, symptom)


async def ask_about_image(image_bytes: bytes, question: str, language: str = "kk", allergens: str = "",
                          health: str = "", symptom: str = "") -> dict:
    """Суретке қатысты сұрақ: «Бағасы қанша?», «Түсі қандай?»"""
    lang_name = LANG_NAMES.get(language, "Kazakh")
    prompt = (f'You are "Kozqaras", an assistant for blind people. The person asks about this photo: "{question}". '
              f"Answer in {lang_name}, at most 40 words, plain spoken sentences. "
              + (f"If the question is about a product, the person must avoid: {allergens}. Check the ingredients for them in any "
                 "language (including derived ingredients) and list any found in \"allergens\"; check the expiry date too "
                 f"(today is {date.today().isoformat()}, set \"expired\"). " if allergens else "")
              + (f"If it is a medicine: the person has these conditions: {health}; compare with the warnings printed on the package. "
                 if health else "")
              + (f"The person currently complains of: {symptom}. " if symptom else "")
              + ("If it is a medicine, only report what is printed on the package, never tell the person to take it, never invent a "
                 "dose, and end with advice to check with a pharmacist or doctor. ")
              + JSON_FORMAT)
    try:
        data = await generate([
            {"text": prompt},
            {"inlineData": {"mimeType": "image/jpeg", "data": base64.b64encode(image_bytes).decode()}},
        ])
    except GeminiError as e:
        return error_result("ask", language, e)
    return _result("ask", language, None, data)
