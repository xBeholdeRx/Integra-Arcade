const http = require("http");
const { WebSocketServer, WebSocket } = require("ws");

const PORT = Number(process.env.PORT || 8765);

// rooms: Map<code, { host: ws, guest: ws | null, rematchReady: Set<ws> }>
const rooms = new Map();

function generateRoomCode() {
  for (let i = 0; i < 100; i++) {
    const code = String(Math.floor(1000 + Math.random() * 9000));
    if (!rooms.has(code)) return code;
  }
  return String(Math.floor(100000 + Math.random() * 900000));
}

function sendJson(ws, payload) {
  if (ws && ws.readyState === WebSocket.OPEN) {
    ws.send(JSON.stringify(payload));
  }
}

function getOpponent(room, ws) {
  if (!room) return null;
  if (room.host === ws) return room.guest;
  if (room.guest === ws) return room.host;
  return null;
}

function leaveCurrentRoom(ws) {
  const code = ws.roomCode;
  if (!code) return;
  ws.roomCode = null;

  const room = rooms.get(code);
  if (!room) return;

  const opponent = getOpponent(room, ws);
  if (opponent) {
    sendJson(opponent, { type: "opponent_left" });
    opponent.roomCode = null;
  }
  rooms.delete(code);
}

const server = http.createServer((req, res) => {
  res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
  res.end("Integra Duel Relay Server OK\n");
});

const wss = new WebSocketServer({ server });

wss.on("connection", (ws) => {
  ws.roomCode = null;
  ws.isAlive = true;

  ws.on("pong", () => {
    ws.isAlive = true;
  });

  ws.on("message", (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString());
    } catch {
      return;
    }

    const type = msg && typeof msg.type === "string" ? msg.type : "";

    if (type === "create") {
      leaveCurrentRoom(ws);
      const code = generateRoomCode();
      rooms.set(code, { host: ws, guest: null, rematchReady: new Set() });
      ws.roomCode = code;
      sendJson(ws, { type: "created", code });
      return;
    }

    if (type === "join") {
      const code = String(msg.code || "").trim();
      const room = rooms.get(code);
      if (!room) {
        sendJson(ws, { type: "error", message: "Комната не найдена" });
        return;
      }
      if (room.guest) {
        sendJson(ws, { type: "error", message: "Комната уже заполнена" });
        return;
      }
      if (room.host === ws) {
        return;
      }

      leaveCurrentRoom(ws);
      room.guest = ws;
      room.rematchReady.clear();
      ws.roomCode = code;

      const seed = Math.floor(Math.random() * 2147483640) + 1;
      sendJson(room.host, { type: "start", code, role: "host", seed });
      sendJson(room.guest, { type: "start", code, role: "guest", seed });
      return;
    }

    const room = ws.roomCode ? rooms.get(ws.roomCode) : null;
    const opponent = getOpponent(room, ws);
    if (!room || !opponent) return;

    if (type === "state") {
      sendJson(opponent, { type: "state", data: msg.data || {} });
    } else if (type === "dead") {
      sendJson(opponent, {
        type: "opponent_dead",
        score: Number(msg.score || 0),
        reason: String(msg.reason || ""),
      });
    } else if (type === "rematch") {
      room.rematchReady.add(ws);
      sendJson(opponent, { type: "opponent_rematch" });
      if (room.rematchReady.size >= 2) {
        room.rematchReady.clear();
        const seed = Math.floor(Math.random() * 2147483640) + 1;
        sendJson(room.host, { type: "start", code: ws.roomCode, role: "host", seed });
        sendJson(room.guest, { type: "start", code: ws.roomCode, role: "guest", seed });
      }
    }
  });

  ws.on("close", () => {
    leaveCurrentRoom(ws);
  });

  ws.on("error", () => {
    leaveCurrentRoom(ws);
  });
});

// Keep-alive heartbeat so idle sockets get cleaned up cleanly
const interval = setInterval(() => {
  wss.clients.forEach((ws) => {
    if (!ws.isAlive) {
      ws.terminate();
      return;
    }
    ws.isAlive = false;
    ws.ping();
  });
}, 25000);

wss.on("close", () => clearInterval(interval));

server.listen(PORT, "0.0.0.0", () => {
  console.log(`Integra Duel Relay listening on port ${PORT}`);
});
