from fastapi import APIRouter, UploadFile, File, Form, HTTPException
from services.ocr_service import extract_text
from services.gemini_service import is_configured
from services.vision_service import analyze_image
from routers.vision import with_audio

router = APIRouter()

@router.post("/read-text")
async def read_text(
    image: UploadFile = File(...),
    language: str = Form("kk"),
    allergens: str = Form(""),
    speak: bool = Form(True),
    speed: float = Form(1.0),
):
    if not image.content_type or not image.content_type.startswith("image/"):
        if not (image.filename or "").lower().endswith((".jpg", ".jpeg", ".png", ".heic", ".webp")):
            raise HTTPException(status_code=400, detail="Please upload an image file.")
    content = await image.read()
    if not content:
        raise HTTPException(status_code=400, detail="The uploaded image is empty.")

    # Gemini қосылған болса — AI оқиды (қазақша жақсы түсінеді). Болмаса — бұрынғыдай Tesseract OCR.
    if is_configured():
        result = await analyze_image(content, mode="read_text", language=language, allergens=allergens)
        return await with_audio(result, speak, language, speed)

    result = extract_text(content)
    return await with_audio({
        "success": True,
        "mode": "read_text",
        "result": result["text"],
        "warning": result["warning"],
        "language": "auto"
    }, speak, language, speed)
