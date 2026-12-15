/**
 * Moroccan Ronda - Online Matchmaking, Trophy Arenas & Persistent Leaderboard
 * Clash Royale-style quick match queue + 5 Moroccan Arenas + Trophy rewards
 */

const fs = require('fs');
const path = require('path');

const DATA_DIR = path.join(__dirname, '../data');
const LEADERBOARD_FILE = path.join(DATA_DIR, 'leaderboard.json');

const ARENAS = [
  { id: 1, key: 'cafe',   nameAr: 'القهوة الشعبية',  nameEn: 'Popular Cafe',    minTrophies: 0,    color: '#a8b3c4' },
  { id: 2, key: 'jemaa',  nameAr: 'ساحة جامع الفنا', nameEn: 'Jemaa El-Fna',    minTrophies: 150,  color: '#38bdf8' },
  { id: 3, key: 'riad',   nameAr: 'رياض فاس',        nameEn: 'Riad Fes',        minTrophies: 350,  color: '#22c55e' },
  { id: 4, key: 'bahia',  nameAr: 'قصر الباهية',     nameEn: 'Bahia Palace',    minTrophies: 700,  color: '#dfb05c' },
  { id: 5, key: 'rayes',  nameAr: 'الرايس الأسطوري', nameEn: 'Grand Rayes',     minTrophies: 1200, color: '#f59e0b' }
];

function getArenaForTrophies(trophies) {
  const t = Math.max(0, Number(trophies) || 0);
  let current = ARENAS[0];
  for (const arena of ARENAS) {
    if (t >= arena.minTrophies) current = arena;
  }
  const next = ARENAS.find(a => a.minTrophies > current.minTrophies) || null;
  return { current, next };
}

class MatchmakingService {
  constructor() {
    this.queue = []; // [{ socketId, playerId, name, avatar, trophies, joinedAt }]
    this.players = new Map(); // playerId -> profile stats
    this.loadLeaderboard();
  }

  loadLeaderboard() {
    try {
      if (!fs.existsSync(DATA_DIR)) {
        fs.mkdirSync(DATA_DIR, { recursive: true });
      }
      if (fs.existsSync(LEADERBOARD_FILE)) {
        const raw = fs.readFileSync(LEADERBOARD_FILE, 'utf8');
        const list = JSON.parse(raw);
        if (Array.isArray(list)) {
          list.forEach(p => {
            if (p && p.id) this.players.set(p.id, p);
          });
        }
      }
    } catch (e) {
      console.warn('Could not load leaderboard file, starting fresh:', e.message);
    }
  }

  saveLeaderboard() {
    try {
      if (!fs.existsSync(DATA_DIR)) {
        fs.mkdirSync(DATA_DIR, { recursive: true });
      }
      const list = Array.from(this.players.values());
      fs.writeFileSync(LEADERBOARD_FILE, JSON.stringify(list, null, 2), 'utf8');
    } catch (e) {
      console.warn('Could not save leaderboard:', e.message);
    }
  }

  getOrCreateProfile(playerData) {
    const id = (playerData && playerData.playerId) || (playerData && playerData.id) || `guest_${Date.now()}`;
    let profile = this.players.get(id);
    if (!profile) {
      profile = {
        id,
        name: (playerData && playerData.name) ? String(playerData.name).trim().slice(0, 16) : 'الرايس',
        avatar: (playerData && playerData.avatar) || 'tarboosh',
        trophies: Math.max(0, parseInt(playerData && playerData.trophies, 10) || 0),
        wins: 0,
        losses: 0,
        streak: 0,
        bestStreak: 0,
        updatedAt: Date.now()
      };
      this.players.set(id, profile);
      this.saveLeaderboard();
    } else {
      if (playerData && playerData.name) profile.name = String(playerData.name).trim().slice(0, 16);
      if (playerData && playerData.avatar) profile.avatar = playerData.avatar;
      profile.updatedAt = Date.now();
    }
    return this.enrichProfile(profile);
  }

  enrichProfile(profile) {
    const { current, next } = getArenaForTrophies(profile.trophies);
    return {
      ...profile,
      arena: current,
      nextArena: next
    };
  }

  recordMatchResult(playerId, didWin, fallbackMeta = {}) {
    if (!playerId || String(playerId).startsWith('bot_')) return null;

    const existing = this.players.get(playerId) || this.getOrCreateProfile({
      id: playerId,
      name: fallbackMeta.name || 'لاعب',
      avatar: fallbackMeta.avatar || 'tarboosh',
      trophies: fallbackMeta.trophies || 0
    });

    const profile = this.players.get(existing.id);
    const prevArena = getArenaForTrophies(profile.trophies).current;

    let delta = 0;
    if (didWin) {
      profile.wins += 1;
      profile.streak += 1;
      if (profile.streak > profile.bestStreak) profile.bestStreak = profile.streak;
      const streakBonus = profile.streak >= 2 ? Math.min(15, (profile.streak - 1) * 5) : 0;
      delta = 30 + streakBonus;
      profile.trophies += delta;
    } else {
      profile.losses += 1;
      profile.streak = 0;
      const penalty = prevArena.id === 1 ? 10 : 15;
      const nextTrophies = Math.max(0, profile.trophies - penalty);
      delta = nextTrophies - profile.trophies;
      profile.trophies = nextTrophies;
    }

    profile.updatedAt = Date.now();
    this.saveLeaderboard();

    const newArenaInfo = getArenaForTrophies(profile.trophies);
    return {
      playerId: profile.id,
      didWin,
      delta,
      trophies: profile.trophies,
      streak: profile.streak,
      wins: profile.wins,
      losses: profile.losses,
      arena: newArenaInfo.current,
      nextArena: newArenaInfo.next,
      promoted: newArenaInfo.current.id > prevArena.id
    };
  }

  getLeaderboard(limit = 25, viewerId = null) {
    const sorted = Array.from(this.players.values())
      .sort((a, b) => (b.trophies - a.trophies) || (b.wins - a.wins));

    const top = sorted.slice(0, limit).map((p, idx) => ({
      rank: idx + 1,
      id: p.id,
      name: p.name,
      avatar: p.avatar,
      trophies: p.trophies,
      wins: p.wins,
      losses: p.losses,
      streak: p.streak,
      arena: getArenaForTrophies(p.trophies).current
    }));

    let myRank = null;
    if (viewerId) {
      const idx = sorted.findIndex(p => p.id === viewerId);
      if (idx !== -1) {
        const p = sorted[idx];
        myRank = {
          rank: idx + 1,
          id: p.id,
          name: p.name,
          avatar: p.avatar,
          trophies: p.trophies,
          wins: p.wins,
          losses: p.losses,
          streak: p.streak,
          arena: getArenaForTrophies(p.trophies).current
        };
      }
    }

    return {
      top,
      myRank,
      totalPlayers: sorted.length,
      arenas: ARENAS
    };
  }

  enqueue(socketId, playerData) {
    // Prevent duplicates
    this.dequeue(socketId);

    const profile = this.getOrCreateProfile(playerData);
    const entry = {
      socketId,
      playerId: profile.id,
      name: profile.name,
      avatar: profile.avatar,
      trophies: profile.trophies,
      arena: profile.arena,
      joinedAt: Date.now()
    };

    this.queue.push(entry);
    return entry;
  }

  dequeue(socketId) {
    const prevLen = this.queue.length;
    this.queue = this.queue.filter(q => q.socketId !== socketId);
    return this.queue.length !== prevLen;
  }

  getQueueEntry(socketId) {
    return this.queue.find(q => q.socketId === socketId) || null;
  }

  getQueueSize() {
    return this.queue.length;
  }

  /**
   * Attempts to pull a 4-player match from the queue.
   * Uses trophy proximity that widens smoothly as wait time grows.
   */
  popReadyMatch() {
    if (this.queue.length < 4) return null;

    // Sort by trophies so players in similar arenas pair together
    const sorted = [...this.queue].sort((a, b) => a.trophies - b.trophies);
    const now = Date.now();

    for (let i = 0; i <= sorted.length - 4; i++) {
      const group = sorted.slice(i, i + 4);
      const spread = group[3].trophies - group[0].trophies;
      const maxWaitSec = Math.max(...group.map(g => (now - g.joinedAt) / 1000));
      const allowedSpread = 150 + Math.floor(maxWaitSec / 4) * 150;

      if (spread <= allowedSpread || maxWaitSec >= 12) {
        const pickedSockets = new Set(group.map(g => g.socketId));
        this.queue = this.queue.filter(q => !pickedSockets.has(q.socketId));
        return group;
      }
    }

    return null;
  }

  /**
   * Pulls a specific player (and up to 3 other waiting players) to start immediately
   * with bot backfill for any remaining seats.
   */
  popGroupForImmediateStart(socketId) {
    const requester = this.getQueueEntry(socketId);
    if (!requester) return null;

    const others = this.queue
      .filter(q => q.socketId !== socketId)
      .sort((a, b) => Math.abs(a.trophies - requester.trophies) - Math.abs(b.trophies - requester.trophies))
      .slice(0, 3);

    const group = [requester, ...others];
    const pickedSockets = new Set(group.map(g => g.socketId));
    this.queue = this.queue.filter(q => !pickedSockets.has(q.socketId));
    return group;
  }
}

module.exports = {
  matchmaking: new MatchmakingService(),
  ARENAS,
  getArenaForTrophies
};
