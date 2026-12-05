# 📱 Közqaras — iPhone-да Expo Go арқылы ашу

1. Компьютерге **Node.js** (LTS) орнатыңыз: https://nodejs.org
2. iPhone-ға App Store-дан **Expo Go** орнатыңыз.
3. Сервер (`backend`) іске қосулы болсын: `uvicorn main:app --host 0.0.0.0 --port 8000`
4. Екінші терминалда `mobile-expo` папкасында:
   ```
   npm install
   npx expo start
   ```
5. Экрандағы QR-ды iPhone-ның **Камерасымен** сканерлеңіз → «Открыть в Expo Go».
6. Камераға, микрофонға, орынға және «Локальная сеть»-ке рұқсат беріңіз.
7. ⚙️ Баптаулар → Сервер мекенжайы → `http://<компьютер-IP>:8000` → **Тексеру**.

QR ашылмаса: `npx expo start --tunnel`.
