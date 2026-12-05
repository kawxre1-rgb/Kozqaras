# 📲 SeeForMe AI (Flutter) — Android-қа APK шығару

APK `mobile/` (Flutter) папкасынан жиналады. Екі жол бар.

## A жолы — GitHub Actions (компьютерге ештеңе орнатпайсыз)
1. GitHub-та жаңа репозиторий ашыңыз (мысалы `SeeForMe-AI`). Сілтеме бәріне ашық болсын десеңіз, **Public** таңдаңыз.
2. Осы папканың **бүкіл** мазмұнын жүктеңіз (`.github` папкасы міндетті түрде кірсін):
   ```
   git init
   git add .
   git commit -m "SeeForMe AI v0.3"
   git branch -M main
   git remote add origin https://github.com/<логин>/SeeForMe-AI.git
   git push -u origin main
   ```
3. **Actions** қойындысында «Android APK (Flutter)» жұмысы өзі басталады (~10–15 мин).
4. Дайын болғанда **Releases** бөлімінде `Kozqaras.apk` шығады. Сол беттің сілтемесін Android телефонда ашып, жүктеп орнатасыз.

## B жолы — өз компьютеріңізде (Flutter SDK + Android Studio керек)
```
cd mobile
flutter create . --platforms=android --org kz.kozqaras --project-name see_for_me_ai
python setup_platforms.py
flutter pub get
flutter build apk --release
```
APK мына жерде болады: `build/app/outputs/flutter-apk/app-release.apk`

## Телефонға орнату
APK файлын ашыңыз → «Белгісіз көздерден орнатуға» рұқсат беріңіз → **Орнату**. Play Protect ескертсе, «Бәрібір орнату» батырмасын басыңыз.

## ⚠️ Сервер
APK — тек қосымшаның өзі. AI талдауы `backend/` серверінде жүреді. Қосымшадағы әдепкі мекенжай (`10.0.2.2`) тек эмуляторға арналған, сондықтан телефонда:
- бір Wi-Fi желісінде: ⚙️ Баптаулар → Сервер мекенжайы → `http://<компьютер-IP>:8000`
- басқа желіде (қазылар, демо): `cloudflared tunnel --url http://localhost:8000` → шыққан `https://...trycloudflare.com` мекенжайын Баптауларға қойыңыз.
