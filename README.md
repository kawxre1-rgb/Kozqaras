# 👁 Kozqaras — AI көмекші (сайт + веб-қосымша)

Көзі нашар көретін адамдарға арналған AI көмекші: камера көреді, қазақша дауыспен айтады.

| Мекенжай | Не ашылады |
|---|---|
| `/` | **Сайт**: мәселе, мүмкіндіктер, қалай жұмыс істейді, технология (3 тілде) |
| `/app/` | **Веб-қосымша**: тірі камера, 7 режим, қазақша AI дауысы, дауыспен басқару, SOS, стерео радар, қаріп/шрифт/контраст |
| `/docs` | API құжаттамасы |

Бәрін бір FastAPI сервері береді (`backend/`). Бірнеше Gemini кілтін қоюға болады: біреуінің лимиті біткенде сервер өзі келесісіне ауысады (`/api/health` → `"keys": 3`). Мобильді нұсқалар (`mobile/` Flutter, `mobile-expo/` Expo) — келесі кезең.

## 🚀 Компьютерде іске қосу
```
cd backend
py -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env        # ішіне GEMINI_API_KEY, GEMINI_API_KEY_2, GEMINI_API_KEY_3 жазыңыз
uvicorn main:app --host 0.0.0.0 --port 8000
```
Браузерде: **http://localhost:8000** (сайт) және **http://localhost:8000/app/** (қосымша).

## 📱 Телефоннан ашу (iPhone / Android)
Телефонда камера тек **HTTPS** арқылы ашылады. Екі жол бар:

**A. Жылдам (уақытша сілтеме):** https://github.com/cloudflare/cloudflared/releases бетінен `cloudflared-windows-amd64.exe` жүктеп, мына команданы іске қосыңыз:
```
.\cloudflared-windows-amd64.exe tunnel --url http://localhost:8000
```
Шыққан `https://….trycloudflare.com` сілтемесін телефонда ашыңыз. Компьютер мен терминал қосулы тұруы керек.

**B. Тұрақты сайт (Render.com, тегін):**
1. Осы кодты GitHub репозиторийіне жүктеңіз (`git push`).
2. https://render.com → GitHub арқылы кіріңіз → **New → Blueprint** → репозиторийді таңдаңыз (`render.yaml` файлын өзі табады).
3. `GEMINI_API_KEY` мәнін енгізіп, **Apply** басыңыз. 3–5 минуттан кейін `https://kozqaras….onrender.com` сілтемесі дайын болады.
> Тегін жоспарда сервер 15 минут қолданылмаса «ұйықтайды», ал бірінші ашылуы ~1 минут алады. Қорғаудың алдында сайтты бір рет ашып, «оятып» қойыңыз.

## 📲 «Қосымша» сияқты орнату
Safari → «Поделиться» → **«На экран Домой»** (Android Chrome: ⋮ → «Добавить на главный экран»). Kozqaras басты экранда бөлек иконка болып тұрады.

---

# Бұрынғы нұсқалар туралы

# SeeForMe AI — v0.3

> ## 📱 Mac жоқ па? `mobile-expo/` нұсқасын қолданыңыз
> **`mobile-expo/`**: iPhone-да да, Android-та да **Expo Go** арқылы Windows-тан бірден ашылады. Ол дәл осы `backend/` серверіне қосылады және барлық функциясы бар (тірі камера, қазақша AI дауысы, 7 режим, дауыспен басқару, SOS, радар, 3 тіл, қаріп өлшемі мен шрифт, контраст).
> Нұсқаулық: **`mobile-expo/README.md`**
>
> `mobile/` (Flutter) нұсқасы да жобада қалды. Ол Android-та жұмыс істейді, ал iPhone-ға орнату үшін Mac + Xcode керек.

## v0.2 (Flutter + бэкенд)

## 🆕 Не қосылды
| Функция | Қайда |
|---|---|
| 📷 **Тірі камера:** камераны бағыттайсыз → «Түсіру» немесе экранды екі рет түрту → нәтиже **бірден дауыстап айтылады** | `screens/camera_screen.dart` |
| 🗣 **Табиғи қазақша дауыс:** сервер жауаппен бірге дайын MP3 жібереді (Microsoft нейрондық дауысы *Айгүл*). Болмаса, телефонның өз дауысы оқиды | `backend/services/tts_service.py`, `services/voice_service.dart` |
| 🧠 **Gemini AI** (тегін): барлық режим шынымен жұмыс істейді. Tesseract енді міндетті емес | `backend/services/gemini_service.py`, `vision_service.py` |
| 🌐 **3 тіл:** қазақша, орысша, ағылшынша (интерфейс + AI жауабы + дауыс) | `lib/l10n.dart` |
| 🎙 **Дауыспен басқару:** батырманы басып тұрып сөйлейсіз: «өнім», «кілтімді тап», «бағасы қанша?», «қайтала», «SOS», «қарпін үлкейт», «орысшаға ауыстыр» | `services/command_service.dart`, `backend/routers/voice.py` |
| 🆘 **SOS:** туысқа Google Maps сілтемесі бар SMS немесе WhatsApp хабарлама, не қоңырау | `widgets/sos_sheet.dart`, `services/sos_service.dart` |
| 🚶 **Жолда режимі:** кедергілер, баспалдақ, көлік туралы қысқа ескертеді (үздіксіз режиммен) | `/api/walk` |
| 🚌 **Автобус режимі:** маршрут нөмірі, бағыты, аялдама атауы | `/api/bus` |
| 🛒 **Өнім көмекшісі:** атауы, бағасы, **мерзімі** (өтсе ескертеді), құрамы, **аллергендер** | `/api/product` |
| 🔤 **Аудару:** суреттегі мәтінді таңдалған тілге аударады | `/api/translate` |
| 🔊 **Стерео радар:** «Затты табу» режимінде сигнал заттың жағынан естіледі (сол немесе оң құлақ) + экранда ⬅️ 🎯 ➡️ | `services/sound_service.dart` |
| 🔠 **Қаріп өлшемі** (90–200%), **шрифт** (Жүйелік / Noto Sans / PT Sans / Noto Serif), **жоғары контраст** (қара-сары) | `screens/settings_screen.dart` |
| 🔁 Үздіксіз режим, ❓ суретке сұрақ, 📳 діріл, сенімділік шкаласы | `camera_screen.dart` |

Бұрынғы құрылым сақталды: `home_screen` → `result_screen`, `ApiService.sendImage`, бұрынғы 4 эндпоинт, OCR (кілт жоқ кезде резерв ретінде).

---

## 🚀 Іске қосу

### 1. Бэкенд (компьютерде)
```powershell
cd backend
py -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
```
`.env` файлын ашып, **`GEMINI_API_KEY=`** жолына кілтті қойыңыз (https://aistudio.google.com/apikey). Сосын серверді іске қосыңыз:
```powershell
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```
Тексеру: http://127.0.0.1:8000/api/health → `"ai": true` болуы керек.
Windows «брандмауэр» терезесін шығарса → **«Разрешить доступ»** батырмасын басыңыз.

### 2. Компьютердің IP мекенжайын табу
PowerShell-де `ipconfig` командасын жазыңыз → **IPv4-адрес** жолынан табасыз, мысалы `192.168.1.10`.
Қосымшада: **⚙️ Баптаулар → Сервер мекенжайы** → `http://192.168.1.10:8000`.

> ⚠️ Телефон мен компьютер **бір желіде** болуы керек. Университет Wi-Fi-ы құрылғылар арасындағы байланысты жауып тастауы мүмкін. Онда телефоннан **хотспот** таратып, компьютерді соған қосыңыз.

### 3. Мобильді қосымша (Flutter)
Алдымен **Flutter SDK** мен **Android Studio** орнатылуы керек (https://docs.flutter.dev/get-started/install). Бұл шамамен 1–2 сағат алады және бірнеше ГБ жүктеледі.
```bash
cd mobile
flutter create . --platforms=android,ios
python setup_platforms.py      # камера, микрофон, орын, SOS рұқсаттарын қосады
flutter pub get
flutter run
```

**Android телефон:** Баптаулар → Телефон туралы → «Нөмір сборки»-ны 7 рет басыңыз → «Для разработчиков» → **USB-отладка** қосыңыз → USB арқылы қосып, `flutter run` деп жазыңыз.
**APK файл** (кез келген Android-қа орнатуға болады): `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`

**iPhone:** ⚠️ iPhone-ға орнату үшін міндетті түрде **Mac + Xcode** керек: `open ios/Runner.xcworkspace` → Signing → Team (тегін Apple ID) → ▶️. Windows-тан iPhone-ға Flutter қосымшасын орнату мүмкін емес.

---

## 🔌 Жаңа API
| Эндпоинт | Өрістер |
|---|---|
| `POST /api/walk`, `/api/bus` | `image`, `language`, `speak`, `speed` |
| `POST /api/product` | `image`, `language`, `allergens` |
| `POST /api/ask` | `image`, `question`, `language` |
| `POST /api/voice-command` | `audio` (m4a) → `{action, mode, target, question, language, heard}` |
| `POST /api/tts` | `text`, `language` → `{audio_base64}` |

Барлық сурет эндпоинттері енді `confidence`, `found`, `direction`, `expired`, `allergens`, `audio_base64` өрістерін де қайтарады.

## ⚠️ Лимиттер
- Gemini тегін деңгейінің лимиті шектеулі (минутына және күніне). Үздіксіз режимді ұзақ қосып қоймаңыз. Интервал `lib/config.dart` файлында (`liveInterval`) өзгертіледі.
- Қазақша дауыс үшін **edge-tts** қолданылады. Бұл Microsoft Edge-тің ресми емес интерфейсі, хакатонға жарайды. Өнімге шығарғанда сол дауыстарды **Azure Speech** арқылы қолданыңыз. Дауыс жасалмаса, телефон өз дауысымен оқиды.

---

# Бастапқы нұсқаулық

# SeeForMe AI — Mobile MVP Starter

Flutter mobile app (Android/iOS) + Python FastAPI backend.

## What's included
- Flutter home screen with Read Text, Describe Scene, Find Object and Translate modes.
- Image selection from camera/gallery.
- API client for FastAPI.
- Text-to-speech output using `flutter_tts`.
- FastAPI endpoints for the four modes.
- OCR integration using `pytesseract` (requires the Tesseract system application).
- Vision AI integration point. Add a provider in `backend/services/vision_service.py` before using scene/object/translation AI.

## Important limitations
This is a starter MVP, not a finished assistive-navigation or medical product.
- AI scene descriptions and object finding are not enabled until a vision provider is configured.
- OCR accuracy depends on image quality, language packs and Tesseract installation.
- Do not rely on this app for crossing roads, avoiding hazards, or making medication decisions.
- The app sends selected images to your backend. Do not upload private images without consent.

## 1. Backend setup (Windows PowerShell)
```powershell
cd backend
py -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```
Open http://127.0.0.1:8000/docs to test the API.

### OCR setup
Install Tesseract OCR separately and add it to PATH. Install language data for `eng`, `rus`, and `kaz` if available in your Tesseract distribution.
Set `TESSERACT_CMD` in `.env` if the executable is not on PATH.

## 2. Flutter setup
Create the Flutter platform folders once:
```bash
cd mobile
flutter create . --platforms=android,ios
flutter pub get
```
Then run:
```bash
flutter run
```

### Connect the phone/emulator to the backend
Set the API base URL in `mobile/lib/config.dart`.
- Android emulator: `http://10.0.2.2:8000`
- iOS simulator: `http://127.0.0.1:8000`
- Physical phone: use your computer's LAN IP, e.g. `http://192.168.1.10:8000`, and keep both devices on the same Wi-Fi.

For Android, allow internet access (Flutter's default Android template normally includes it). For camera use, add camera/photo permission descriptions as required by the generated platform project and OS version.

## 3. Vision AI integration
Implement `analyze_image()` in `backend/services/vision_service.py` using the vision model/API chosen by your team. Keep API keys on the backend in `.env`; never put secrets in Flutter or commit `.env`.

## API endpoints
- `GET /api/health`
- `POST /api/read-text` (`image` file)
- `POST /api/describe-scene` (`image` file, optional `language`)
- `POST /api/find-object` (`image` file, `target`, optional `language`)
- `POST /api/translate` (`image` file, `target_language`)

## Run notes
The Flutter app can select an image and call the backend. Read Text uses OCR when configured. Other AI modes return a clear setup message until a vision provider is connected.
