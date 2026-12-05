import io
import os
from PIL import Image, ImageStat
import pytesseract
from dotenv import load_dotenv

load_dotenv()
tesseract_cmd = os.getenv("TESSERACT_CMD")
if tesseract_cmd:
    pytesseract.pytesseract.tesseract_cmd = tesseract_cmd

def extract_text(image_bytes: bytes) -> dict:
    try:
        image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        if min(image.size) < 250:
            return {
                "text": "",
                "warning": "Сурет ажыратымдылығы төмен. Жақынырақ түсіріп, қайта көріңіз."
            }
        brightness = sum(ImageStat.Stat(image).mean) / 3
        if brightness < 35:
            warning = "Сурет тым қараңғы болуы мүмкін."
        else:
            warning = None

        text = pytesseract.image_to_string(image, lang="kaz+rus+eng")
        text = "\n".join(line.strip() for line in text.splitlines() if line.strip())
        if not text:
            warning = warning or (
                "Мәтін табылмады. Tesseract тілдік пакеттерін тексеріңіз "
                "немесе анық сурет түсіріңіз."
            )
        return {"text": text, "warning": warning}
    except pytesseract.TesseractNotFoundError:
        return {
            "text": "",
            "warning": "Tesseract орнатылмаған. README ішіндегі OCR орнату нұсқауын қараңыз."
        }
    except Exception as exc:
        return {"text": "", "warning": f"Суретті оқу кезінде қате шықты: {exc}"}
