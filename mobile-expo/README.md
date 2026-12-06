# 📱 Közqaras — Expo Go нұсқасы (iPhone және Android)

Сервердегі Közqaras веб-қосымшасын (`/app/`) телефонда толық экранда ашады. Камера, дауыс, 8 режим және SOS сол жерде.

## Іске қосу
1. Компьютерге **Node.js** (LTS) орнатыңыз: https://nodejs.org
2. Телефонға App Store немесе Google Play-ден **Expo Go** орнатыңыз. Expo Go-да өз Expo аккаунтыңызға кіріңіз.
3. Серверді қосыңыз (`backend` папкасында): `uvicorn main:app --host 0.0.0.0 --port 8000`
4. **HTTPS сілтеме алыңыз** (iPhone камерасы мен микрофоны тек HTTPS-те жұмыс істейді):
   `cloudflared-windows-amd64.exe tunnel --url http://localhost:8000` → `https://….trycloudflare.com`
5. Осы папкада:
   ```
   npm install
   npx expo login
   npx expo start
   ```
   QR-ды телефонмен сканерлеңіз (iPhone: Камера, Android: Expo Go → Scan QR).
6. Бірінші ашқанда сервер мекенжайын жазыңыз → **Тексеру** → **Сақтау**.
   Кейін өзгерту үшін: төменгі сол жақ бұрыштағы 🌐 батырмасы.

QR ашылмаса: `npx expo start --tunnel`.
