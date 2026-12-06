"""ISSAI (Назарбаев Университеті) қазақ дауысын жүктеу — бір рет жасалады (~128 МБ).

Іске қосу (backend папкасында):  python download_issai.py
"""
import os
import sys

import httpx

BASE = "https://huggingface.co/rhasspy/piper-voices/resolve/main/kk/kk_KZ/issai/high/"
FILES = ["kk_KZ-issai-high.onnx.json", "kk_KZ-issai-high.onnx"]
DEST = os.path.join(os.path.dirname(os.path.abspath(__file__)), "models")
os.makedirs(DEST, exist_ok=True)

for name in FILES:
    path = os.path.join(DEST, name)
    if os.path.exists(path) and os.path.getsize(path) > 1000:
        print(f"✓ бар: {name}")
        continue
    print(f"↓ жүктеліп жатыр: {name}")
    with httpx.stream("GET", BASE + name, follow_redirects=True, timeout=120) as r:
        r.raise_for_status()
        total = int(r.headers.get("content-length", 0))
        done = 0
        with open(path + ".part", "wb") as f:
            for chunk in r.iter_bytes(1 << 20):
                f.write(chunk)
                done += len(chunk)
                if total:
                    sys.stdout.write(f"\r   {done * 100 // total}%  ({done >> 20} / {total >> 20} МБ)")
                    sys.stdout.flush()
    os.replace(path + ".part", path)
    print(f"\n✓ дайын: {name}")
print("\nISSAI дауысы дайын. Серверді қайта қосыңыз.")
