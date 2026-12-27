# Integra Duel Relay Server (Render.com)

Крошечный WebSocket-сервер для сетевых дуэлей по 4-значному коду комнаты.

## Как бесплатно выложить на Render.com за 2 минуты
1. Зайди на [render.com](https://render.com) и войди через **GitHub** (`xBeholdeRx`).
2. Нажми **New +** → **Web Service**.
3. Выбери репозиторий **`Integra-Arcade`**.
4. Заполни поля:
   - **Name:** `integra-duel` (или любое другое)
   - **Root Directory:** `relay_server`
   - **Runtime:** `Node`
   - **Build Command:** `npm install`
   - **Start Command:** `npm start`
   - **Instance Type:** **Free** (бесплатный)
5. Нажми **Create Web Service**.
6. Через 1–2 минуты Render выдаст адрес вида `https://integra-duel.onrender.com`.
7. В игре открой **Дуэль (Сеть)** и вставь адрес, заменив `https://` на **`wss://`**:
   ```text
   wss://integra-duel.onrender.com
   ```
   Игра запомнит этот адрес автоматически!

## Локальный запуск для теста на одном ПК
```powershell
cd relay_server
npm install
npm start
```
Сервер запустится на `ws://127.0.0.1:8765`.
