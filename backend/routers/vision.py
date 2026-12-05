from fastapi import APIRouter, UploadFile, File, Form, HTTPException
from services.vision_service import analyze_image, ask_about_image
from services.tts_service import synthesize_b64

router = APIRouter()

async def read_image(image: UploadFile) -> bytes:
    if not image.content_type or not image.content_type.startswith("image/"):
        # Кейбір телефондар content_type жібермейді — файл атына қараймыз
        name = (image.filename or "").lower()
        if not name.endswith((".jpg", ".jpeg", ".png", ".heic", ".webp")):
            raise HTTPException(status_code=400, detail="Please upload an image file.")
    data = await image.read()
    if not data:
        raise HTTPException(status_code=400, detail="The uploaded image is empty.")
    return data


async def with_audio(result: dict, speak: bool, language: str, speed: float) -> dict:
    """Жауапқа бірден дайын қазақша/орысша/ағылшынша аудионы (MP3, base64) қосамыз."""
    if speak and result.get("result"):
        text = result["result"]
        if result.get("warning") and result.get("success"):
            text = f'{result["warning"]}. {text}'
        result["audio_base64"] = await synthesize_b64(text, language, speed)
    return result


async def run(image, mode, language, target=None, allergens="", live=False, speak=True, speed=1.0, health="", symptom=""):
    data = await read_image(image)
    result = await analyze_image(data, mode=mode, language=language, target=target, allergens=allergens, live=live,
                                 health=health, symptom=symptom)
    return await with_audio(result, speak, language, speed)


@router.post("/describe-scene")
async def describe_scene(image: UploadFile = File(...), language: str = Form("kk"),
                         live: bool = Form(False), speak: bool = Form(True), speed: float = Form(1.0)):
    return await run(image, "describe_scene", language, live=live, speak=speak, speed=speed)

@router.post("/find-object")
async def find_object(
    image: UploadFile = File(...),
    target: str = Form(...),
    language: str = Form("kk"),
    live: bool = Form(False), speak: bool = Form(True), speed: float = Form(1.0),
):
    return await run(image, "find_object", language, target=target, live=live, speak=speak, speed=speed)

@router.post("/translate")
async def translate_image(
    image: UploadFile = File(...),
    target_language: str = Form("kk"),
    speak: bool = Form(True), speed: float = Form(1.0),
):
    return await run(image, "translate", target_language, speak=speak, speed=speed)


# ---------- Жаңа режимдер ----------

@router.post("/walk")
async def walk(image: UploadFile = File(...), language: str = Form("kk"), target: str = Form(""),
               live: bool = Form(True), speak: bool = Form(True), speed: float = Form(1.0)):
    """Жолда режимі: кедергілер, бағдаршам, көліктер (маркасы, түсі, нөмірі, автобус маршруты) және күткен көлік."""
    return await run(image, "walk", language, target=target.strip() or None, live=live, speak=speak, speed=speed)

@router.post("/bus")
async def bus(image: UploadFile = File(...), language: str = Form("kk"),
              speak: bool = Form(True), speed: float = Form(1.0)):
    """Автобус режимі: маршрут нөмірі, бағыты, аялдама атауы."""
    return await run(image, "bus", language, speak=speak, speed=speed)

@router.post("/product")
async def product(image: UploadFile = File(...), language: str = Form("kk"), allergens: str = Form(""),
                  speak: bool = Form(True), speed: float = Form(1.0)):
    """Өнім көмекшісі: атауы, бағасы, мерзімі, құрамы, аллергендер."""
    return await run(image, "product", language, allergens=allergens, speak=speak, speed=speed)

@router.post("/medicine")
async def medicine(image: UploadFile = File(...), language: str = Form("kk"), allergens: str = Form(""),
                   health: str = Form(""), symptom: str = Form(""),
                   speak: bool = Form(True), speed: float = Form(1.0)):
    """Дәрі көмекшісі: атауы, не үшін, мерзімі, қаптамадағы ескертулер мен адамның жағдайы."""
    return await run(image, "medicine", language, allergens=allergens, speak=speak, speed=speed, health=health, symptom=symptom)

@router.post("/ask")
async def ask(image: UploadFile = File(...), question: str = Form(...), language: str = Form("kk"),
              allergens: str = Form(""), health: str = Form(""), symptom: str = Form(""),
              speak: bool = Form(True), speed: float = Form(1.0)):
    """Суретке сұрақ қою: «Бағасы қанша?»"""
    data = await read_image(image)
    result = await ask_about_image(data, question, language, allergens, health, symptom)
    return await with_audio(result, speak, language, speed)
