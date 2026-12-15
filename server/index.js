/**
 * Moroccan Ronda (الروندا) - Main Server (Online Matchmaking + LAN + Leaderboard)
 * Express + Socket.io + Online Queue + Turn Timer + Emotes + QR Code Generator
 */

const express = require('express');
const http = require('http');
const path = require('path');
const os = require('os');
const cors = require('cors');
const { Server } = require('socket.io');
const QRCode = require('qrcode');

const roomManager = require('./game/roomManager');
const RondaBotAI = require('./game/botAI');
const { matchmaking } = require('./game/matchmaking');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: { origin: '*' }
});

const PORT = process.env.PORT || 3000;
const AUTO_FILL_BOTS_SECONDS = 18;
const ONLINE_TURN_TIMEOUT_MS = 20000;

// Track per-room turn timers & hand auto-advance timers
const roomTurnTimers = new Map();
const roomNextHandTimers = new Map();

app.use(cors());
app.use(express.json());
app.use(express.static(path.join(__dirname, '../public')));

function getLocalNetworkAddresses() {
  const interfaces = os.networkInterfaces();
  const addresses = [];

  for (const name of Object.keys(interfaces)) {
    for (const iface of interfaces[name]) {
      if (iface.family === 'IPv4' && !iface.internal) {
        addresses.push({
          name: name,
          ip: iface.address,
          url: `http://${iface.address}:${PORT}`
        });
      }
    }
  }

  if (addresses.length === 0) {
    addresses.push({
      name: 'localhost',
      ip: '127.0.0.1',
      url: `http://localhost:${PORT}`
    });
  }

  return addresses;
}

// Health check for Render / Railway / Fly.io
app.get('/api/health', (req, res) => {
  res.json({
    ok: true,
    onlinePlayers: io.engine.clientsCount,
    inQueue: matchmaking.getQueueSize(),
    activeRooms: roomManager.rooms.size,
    uptime: Math.floor(process.uptime())
  });
});

// Global Leaderboard & Arenas API
app.get('/api/leaderboard', (req, res) => {
  const viewerId = req.query.playerId || null;
  const limit = Math.min(50, Math.max(5, parseInt(req.query.limit, 10) || 25));
  res.json(matchmaking.getLeaderboard(limit, viewerId));
});

// Local Network Info & QR Code
app.get('/api/network-info', async (req, res) => {
  try {
    const netAddresses = getLocalNetworkAddresses();
    const primaryAddress = netAddresses[0] || { ip: 'localhost', url: `http://localhost:${PORT}` };
    const roomCode = req.query.room || '';

    const targetUrl = roomCode
      ? `${primaryAddress.url}/?room=${roomCode}`
      : primaryAddress.url;

    const qrDataUrl = await QRCode.toDataURL(targetUrl, {
      margin: 2,
      scale: 8,
      color: {
        dark: '#0f172a',
        light: '#ffffff'
      }
    });

    res.json({
      port: PORT,
      primaryUrl: targetUrl,
      addresses: netAddresses,
      qrDataUrl: qrDataUrl
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.get('/api/qr', async (req, res) => {
  const url = req.query.url;
  if (!url) return res.status(400).send('URL is required');
  try {
    const qrDataUrl = await QRCode.toDataURL(url, { margin: 2, scale: 6 });
    res.json({ qr: qrDataUrl });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Broadcast live global online counter
function broadcastOnlineStats() {
  io.emit('online_stats', {
    onlinePlayers: io.engine.clientsCount,
    inQueue: matchmaking.getQueueSize(),
    activeRooms: roomManager.rooms.size
  });
}

function clearRoomTimers(roomCode) {
  if (roomTurnTimers.has(roomCode)) {
    clearTimeout(roomTurnTimers.get(roomCode));
    roomTurnTimers.delete(roomCode);
  }
  if (roomNextHandTimers.has(roomCode)) {
    clearTimeout(roomNextHandTimers.get(roomCode));
    roomNextHandTimers.delete(roomCode);
  }
}

function broadcastRoomState(roomCode) {
  const room = roomManager.getRoom(roomCode);
  if (!room) return;

  room.seats.forEach(slot => {
    if (slot.player && slot.player.connected && !slot.player.isBot) {
      const state = roomManager.getPublicRoomState(roomCode, slot.player.socketId);
      io.to(slot.player.socketId).emit('room_state', state);
    }
  });

  room.spectators.forEach(spec => {
    const state = roomManager.getPublicRoomState(roomCode, spec.socketId);
    io.to(spec.socketId).emit('room_state', state);
  });
}

/**
 * Records trophy rewards & arena promotions when an Online Match finishes
 */
function finalizeMatchRewardsIfNeeded(roomCode) {
  const room = roomManager.getRoom(roomCode);
  if (!room || !room.game || !room.game.isMatchOver || room.rewardsRecorded) return;

  room.rewardsRecorded = true;
  clearRoomTimers(roomCode);
  room.turnDeadline = null;

  const winnerTeam = room.game.winnerTeam;
  room.seats.forEach(slot => {
    if (slot.player && !slot.player.isBot && slot.player.connected) {
      const didWin = slot.team === winnerTeam;
      const reward = matchmaking.recordMatchResult(slot.player.id, didWin, {
        name: slot.player.name,
        avatar: slot.player.avatar,
        trophies: slot.player.trophies
      });
      if (reward) {
        slot.player.trophies = reward.trophies;
        io.to(slot.player.socketId).emit('match_rewards', reward);
      }
    }
  });
}

/**
 * In Online Matches, auto-advances to the next hand after 5s so nobody stalls
 */
function scheduleAutoNextHandIfNeeded(roomCode) {
  const room = roomManager.getRoom(roomCode);
  if (!room || !room.isOnlineMatch || !room.game) return;
  if (room.game.state !== 'ROUND_OVER' || room.game.isMatchOver) return;

  if (roomNextHandTimers.has(roomCode)) {
    clearTimeout(roomNextHandTimers.get(roomCode));
  }

  const timer = setTimeout(() => {
    roomNextHandTimers.delete(roomCode);
    const liveRoom = roomManager.getRoom(roomCode);
    if (!liveRoom || !liveRoom.game) return;
    if (liveRoom.game.state === 'ROUND_OVER' && !liveRoom.game.isMatchOver) {
      liveRoom.game.startNewHand();
      broadcastRoomState(roomCode);
      advanceTurnLoop(roomCode, 1800);
    }
  }, 5500);

  roomNextHandTimers.set(roomCode, timer);
}

/**
 * Schedules a 20s turn timer for human players in Online Matches
 */
function scheduleHumanTurnTimer(roomCode, expectedSeat) {
  if (roomTurnTimers.has(roomCode)) {
    clearTimeout(roomTurnTimers.get(roomCode));
    roomTurnTimers.delete(roomCode);
  }

  const room = roomManager.getRoom(roomCode);
  if (!room || !room.isOnlineMatch || !room.game || room.game.state !== 'PLAYING') {
    if (room) room.turnDeadline = null;
    return;
  }

  const seatSlot = room.seats[expectedSeat];
  if (!seatSlot || !seatSlot.player || seatSlot.player.isBot) {
    room.turnDeadline = null;
    return;
  }

  room.turnDeadline = Date.now() + ONLINE_TURN_TIMEOUT_MS;
  broadcastRoomState(roomCode);

  const timer = setTimeout(() => {
    roomTurnTimers.delete(roomCode);
    const liveRoom = roomManager.getRoom(roomCode);
    if (!liveRoom || !liveRoom.game || liveRoom.game.state !== 'PLAYING') return;
    if (liveRoom.game.currentTurn !== expectedSeat) return;

    const autoCard = RondaBotAI.chooseCard(liveRoom.game, expectedSeat);
    if (!autoCard) return;

    const result = liveRoom.game.playCard(expectedSeat, autoCard.id);
    if (!result.success) return;

    io.to(roomCode).emit('card_played_action', {
      playerIndex: expectedSeat,
      card: result.playedCard,
      result: result.captureResult,
      autoPlayed: true,
      state: liveRoom.game.getPublicState()
    });

    handlePostMove(roomCode);
  }, ONLINE_TURN_TIMEOUT_MS);

  roomTurnTimers.set(roomCode, timer);
}

function handlePostMove(roomCode) {
  const room = roomManager.getRoom(roomCode);
  if (!room || !room.game) return;

  if (room.game.isMatchOver) {
    finalizeMatchRewardsIfNeeded(roomCode);
    broadcastRoomState(roomCode);
    return;
  }

  if (room.game.state === 'ROUND_OVER') {
    room.turnDeadline = null;
    if (roomTurnTimers.has(roomCode)) {
      clearTimeout(roomTurnTimers.get(roomCode));
      roomTurnTimers.delete(roomCode);
    }
    broadcastRoomState(roomCode);
    scheduleAutoNextHandIfNeeded(roomCode);
    return;
  }

  broadcastRoomState(roomCode);
  advanceTurnLoop(roomCode);
}

/**
 * Coordinates bot turns and human turn timers seamlessly
 */
function advanceTurnLoop(roomCode, initialDelay = 0) {
  const room = roomManager.getRoom(roomCode);
  if (!room || room.status !== 'PLAYING' || !room.game) return;

  const game = room.game;
  if (game.state !== 'PLAYING') return;

  const currentSeat = game.currentTurn;
  const currentSeatSlot = room.seats[currentSeat];

  if (currentSeatSlot && currentSeatSlot.player && currentSeatSlot.player.isBot) {
    room.turnDeadline = null;
    const delay = initialDelay + Math.floor(Math.random() * 500) + 1250;

    setTimeout(() => {
      const liveRoom = roomManager.getRoom(roomCode);
      if (!liveRoom || !liveRoom.game || liveRoom.game.state !== 'PLAYING' || liveRoom.game.currentTurn !== currentSeat) {
        return;
      }

      const botCard = RondaBotAI.chooseCard(liveRoom.game, currentSeat);
      if (!botCard) return;

      const result = liveRoom.game.playCard(currentSeat, botCard.id);
      if (!result.success) return;

      io.to(roomCode).emit('card_played_action', {
        playerIndex: currentSeat,
        card: botCard,
        result: result.captureResult,
        state: liveRoom.game.getPublicState()
      });

      handlePostMove(roomCode);
    }, delay);
  } else if (room.isOnlineMatch) {
    scheduleHumanTurnTimer(roomCode, currentSeat);
  }
}

/**
 * Launches a matched online room from a group of 1..4 human players
 */
function launchMatchedOnlineGame(humanGroup) {
  if (!humanGroup || humanGroup.length === 0) return;

  // Keep only currently connected sockets
  const activeHumans = humanGroup.filter(entry => io.sockets.sockets.has(entry.socketId));
  if (activeHumans.length === 0) return;

  const room = roomManager.createMatchmadeRoom(activeHumans, { targetScore: 41 });
  if (!room) return;

  // Join all human sockets to the Socket.io room
  activeHumans.forEach(entry => {
    const sock = io.sockets.sockets.get(entry.socketId);
    if (sock) sock.join(room.code);
  });

  const startRes = roomManager.startGame(room.code, activeHumans[0].socketId);
  if (!startRes.success) return;

  io.to(room.code).emit('match_found', {
    roomCode: room.code,
    players: room.seats.map(s => ({
      seat: s.seat,
      team: s.team,
      name: s.player.name,
      avatar: s.player.avatar,
      trophies: s.player.trophies,
      isBot: s.player.isBot
    }))
  });

  broadcastRoomState(room.code);
  broadcastOnlineStats();
  advanceTurnLoop(room.code, 2200);
}

// 1-second Matchmaking Heartbeat: matches 4 humans or notifies queue progress / auto-fills after 18s
setInterval(() => {
  if (matchmaking.getQueueSize() === 0) return;

  // 1. Check if 4 real players are ready
  let readyGroup = matchmaking.popReadyMatch();
  while (readyGroup) {
    launchMatchedOnlineGame(readyGroup);
    readyGroup = matchmaking.popReadyMatch();
  }

  // 2. Check if any queued player waited >= AUTO_FILL_BOTS_SECONDS -> auto-launch with bots
  const now = Date.now();
  const oldestTimedOut = matchmaking.queue.find(q => (now - q.joinedAt) >= AUTO_FILL_BOTS_SECONDS * 1000);
  if (oldestTimedOut) {
    const group = matchmaking.popGroupForImmediateStart(oldestTimedOut.socketId);
    if (group) launchMatchedOnlineGame(group);
  }

  // 3. Emit live queue progress to remaining searching players
  const qSize = matchmaking.getQueueSize();
  const onlinePlayers = io.engine.clientsCount;
  matchmaking.queue.forEach(entry => {
    const elapsedSec = Math.floor((now - entry.joinedAt) / 1000);
    io.to(entry.socketId).emit('matchmaking_status', {
      playersFound: Math.min(4, qSize),
      elapsedSec,
      autoFillAtSec: AUTO_FILL_BOTS_SECONDS,
      onlinePlayers
    });
  });
}, 1000);

// Socket.io Connection Handling
io.on('connection', (socket) => {
  broadcastOnlineStats();

  // Register / sync persistent profile
  socket.on('register_profile', (data, callback) => {
    const profile = matchmaking.getOrCreateProfile(data || {});
    if (callback) callback({ success: true, profile });
  });

  // Leaderboard query
  socket.on('get_leaderboard', (data, callback) => {
    const viewerId = data && data.playerId ? data.playerId : null;
    if (callback) callback(matchmaking.getLeaderboard(25, viewerId));
  });

  // Online Quick Matchmaking (Clash Royale style)
  socket.on('join_matchmaking', (data, callback) => {
    try {
      // Leave any prior room cleanly
      const oldRoom = roomManager.socketToRoom.get(socket.id);
      if (oldRoom) {
        roomManager.leaveRoom(socket.id);
        socket.leave(oldRoom);
      }

      const entry = matchmaking.enqueue(socket.id, {
        playerId: data?.playerId || socket.id,
        name: (data?.playerName || 'الرايس').trim(),
        avatar: data?.playerAvatar || 'tarboosh',
        trophies: data?.trophies || 0
      });

      broadcastOnlineStats();

      const readyGroup = matchmaking.popReadyMatch();
      if (readyGroup) {
        launchMatchedOnlineGame(readyGroup);
        if (callback) callback({ success: true, matchedImmediately: true });
        return;
      }

      if (callback) {
        callback({
          success: true,
          matchedImmediately: false,
          playersFound: Math.min(4, matchmaking.getQueueSize()),
          autoFillAtSec: AUTO_FILL_BOTS_SECONDS,
          profile: entry
        });
      }
    } catch (err) {
      if (callback) callback({ success: false, error: err.message });
    }
  });

  socket.on('cancel_matchmaking', () => {
    matchmaking.dequeue(socket.id);
    broadcastOnlineStats();
  });

  // Player chooses "Play Now with Bots" while in queue
  socket.on('matchmaking_fill_bots', () => {
    const group = matchmaking.popGroupForImmediateStart(socket.id);
    if (group) {
      launchMatchedOnlineGame(group);
    }
  });

  // Create Private Room (works over Internet OR Local Wi-Fi)
  socket.on('create_room', (data, callback) => {
    try {
      matchmaking.dequeue(socket.id);
      const profile = matchmaking.getOrCreateProfile({
        playerId: data.playerId || socket.id,
        name: (data.playerName || 'الرايس').trim(),
        avatar: data.playerAvatar || 'tarboosh',
        trophies: data.trophies || 0
      });

      const hostData = {
        socketId: socket.id,
        id: profile.id,
        name: profile.name,
        avatar: profile.avatar,
        trophies: profile.trophies
      };

      const room = roomManager.createRoom(hostData, {
        targetScore: parseInt(data.targetScore, 10) || 41,
        mode: data.mode || '2v2'
      });

      socket.join(room.code);
      const state = roomManager.getPublicRoomState(room.code, socket.id);
      if (callback) callback({ success: true, roomCode: room.code, state });
      broadcastRoomState(room.code);
      broadcastOnlineStats();
    } catch (err) {
      if (callback) callback({ success: false, error: err.message });
    }
  });

  // Join Private Room
  socket.on('join_room', (data, callback) => {
    try {
      matchmaking.dequeue(socket.id);
      const code = (data.roomCode || '').toUpperCase().trim();
      const profile = matchmaking.getOrCreateProfile({
        playerId: data.playerId || socket.id,
        name: (data.playerName || 'لاعب').trim(),
        avatar: data.playerAvatar || 'fez',
        trophies: data.trophies || 0
      });

      const playerData = {
        socketId: socket.id,
        id: profile.id,
        name: profile.name,
        avatar: profile.avatar,
        trophies: profile.trophies
      };

      const result = roomManager.joinRoom(code, playerData, socket.id);
      if (!result.success) {
        if (callback) callback({ success: false, error: result.error });
        return;
      }

      socket.join(code);
      const state = roomManager.getPublicRoomState(code, socket.id);
      if (callback) callback({ success: true, roomCode: code, seat: result.seat, state });
      broadcastRoomState(code);
      broadcastOnlineStats();
    } catch (err) {
      if (callback) callback({ success: false, error: err.message });
    }
  });

  socket.on('fill_bots', () => {
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (!roomCode) return;
    roomManager.fillWithBots(roomCode);
    broadcastRoomState(roomCode);
  });

  socket.on('remove_bot', (data) => {
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (!roomCode) return;
    roomManager.removeBot(roomCode, data.seat);
    broadcastRoomState(roomCode);
  });

  socket.on('switch_seat', (data) => {
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (!roomCode) return;
    roomManager.switchSeat(roomCode, socket.id, data.targetSeat);
    broadcastRoomState(roomCode);
  });

  socket.on('start_game', () => {
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (!roomCode) return;

    const result = roomManager.startGame(roomCode, socket.id);
    if (result.success) {
      io.to(roomCode).emit('game_started', {
        roomCode: roomCode,
        message: 'بدات اللعبة! حظ موفق للجميع'
      });
      broadcastRoomState(roomCode);
      advanceTurnLoop(roomCode, 1400);
    }
  });

  socket.on('play_card', (data, callback) => {
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (!roomCode) return;

    const room = roomManager.getRoom(roomCode);
    if (!room || !room.game || room.status !== 'PLAYING') return;

    const seat = room.seats.find(s => s.player && s.player.socketId === socket.id);
    if (!seat) return;

    const result = room.game.playCard(seat.seat, data.cardId);
    if (!result.success) {
      if (callback) callback({ success: false, error: result.error });
      return;
    }

    if (roomTurnTimers.has(roomCode)) {
      clearTimeout(roomTurnTimers.get(roomCode));
      roomTurnTimers.delete(roomCode);
    }

    if (callback) callback({ success: true });

    io.to(roomCode).emit('card_played_action', {
      playerIndex: seat.seat,
      card: result.playedCard,
      result: result.captureResult,
      state: room.game.getPublicState()
    });

    handlePostMove(roomCode);
  });

  // Clash Royale-style Floating Seat Emotes
  socket.on('send_emote', (data) => {
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (!roomCode) return;
    const room = roomManager.getRoom(roomCode);
    if (!room) return;

    const seat = room.seats.find(s => s.player && s.player.socketId === socket.id);
    if (!seat) return;

    io.to(roomCode).emit('player_emote', {
      seat: seat.seat,
      senderName: seat.player.name,
      emoteId: data?.emoteId || 'ronda',
      text: String(data?.text || 'روندا!').slice(0, 24)
    });
  });

  socket.on('leave_game', () => {
    matchmaking.dequeue(socket.id);
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (roomCode) {
      const remainingRoom = roomManager.leaveRoom(socket.id);
      socket.leave(roomCode);
      socket.emit('left_game_success');
      if (remainingRoom) {
        broadcastRoomState(roomCode);
        if (remainingRoom.status === 'PLAYING') advanceTurnLoop(roomCode);
      } else {
        clearRoomTimers(roomCode);
      }
    }
    broadcastOnlineStats();
  });

  socket.on('next_hand', () => {
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (!roomCode) return;
    const room = roomManager.getRoom(roomCode);
    if (!room || !room.game) return;

    if (room.game.state === 'ROUND_OVER' && !room.game.isMatchOver) {
      if (roomNextHandTimers.has(roomCode)) {
        clearTimeout(roomNextHandTimers.get(roomCode));
        roomNextHandTimers.delete(roomCode);
      }
      room.game.startNewHand();
      broadcastRoomState(roomCode);
      advanceTurnLoop(roomCode, 1600);
    }
  });

  socket.on('restart_match', () => {
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (!roomCode) return;
    const room = roomManager.getRoom(roomCode);
    if (!room || !room.game) return;

    clearRoomTimers(roomCode);
    room.game.startMatch();
    room.status = 'PLAYING';
    room.rewardsRecorded = false;
    broadcastRoomState(roomCode);
    advanceTurnLoop(roomCode, 1600);
  });

  socket.on('send_chat', (data) => {
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (!roomCode) return;

    const chatMsg = roomManager.addChatMessage(roomCode, socket.id, data);
    if (chatMsg) {
      io.to(roomCode).emit('chat_message', chatMsg);
    }
  });

  socket.on('disconnect', () => {
    matchmaking.dequeue(socket.id);
    const roomCode = roomManager.socketToRoom.get(socket.id);
    if (roomCode) {
      const remainingRoom = roomManager.leaveRoom(socket.id);
      if (remainingRoom) {
        broadcastRoomState(roomCode);
        if (remainingRoom.status === 'PLAYING') advanceTurnLoop(roomCode);
      } else {
        clearRoomTimers(roomCode);
      }
    }
    broadcastOnlineStats();
  });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`\n======================================================`);
  console.log(`MOROCCAN RONDA (الروندا المغربية) - ONLINE & LAN SERVER`);
  console.log(`======================================================`);
  const addresses = getLocalNetworkAddresses();
  console.log(`\nListening on port ${PORT}:`);
  addresses.forEach(addr => {
    console.log(`  - ${addr.name.padEnd(12)}: ${addr.url}`);
  });
  console.log(`======================================================\n`);
});
