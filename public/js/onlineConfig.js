/**
 * Moroccan Ronda - Online Server Configuration & Local Player Profile / Arenas (v4.1)
 * Supports automatic live server discovery via GitHub Pages (server-url.json),
 * so installed Android APKs never need reinstalling when the backend URL changes!
 */

(function () {
  const DEFAULT_CLOUD_SERVER_URL = 'https://bf9a695c8e6c7e.app.lhr.life';
  const REMOTE_CONFIG_URL = 'https://mohammed-el-baraka.github.io/ronda/server-url.json';

  const ARENAS = [
    { id: 1, key: 'cafe',  nameAr: 'القهوة الشعبية',  nameEn: 'Popular Cafe', minTrophies: 0,    color: '#a8b3c4' },
    { id: 2, key: 'jemaa', nameAr: 'ساحة جامع الفنا', nameEn: 'Jemaa El-Fna', minTrophies: 150,  color: '#38bdf8' },
    { id: 3, key: 'riad',  nameAr: 'رياض فاس',        nameEn: 'Riad Fes',     minTrophies: 350,  color: '#22c55e' },
    { id: 4, key: 'bahia', nameAr: 'قصر الباهية',     nameEn: 'Bahia Palace', minTrophies: 700,  color: '#dfb05c' },
    { id: 5, key: 'rayes', nameAr: 'الرايس الأسطوري', nameEn: 'Grand Rayes',  minTrophies: 1200, color: '#f59e0b' }
  ];

  let discoveredServerUrl = '';

  function getArenaForTrophies(trophies) {
    const t = Math.max(0, Number(trophies) || 0);
    let current = ARENAS[0];
    for (const a of ARENAS) {
      if (t >= a.minTrophies) current = a;
    }
    const next = ARENAS.find(a => a.minTrophies > current.minTrophies) || null;
    const progressPct = next
      ? Math.min(100, Math.round(((t - current.minTrophies) / (next.minTrophies - current.minTrophies)) * 100))
      : 100;
    return { current, next, progressPct };
  }

  function generatePlayerId() {
    return 'p_' + Date.now().toString(36) + '_' + Math.random().toString(36).slice(2, 8);
  }

  function loadProfile() {
    try {
      const raw = localStorage.getItem('ronda_player_profile');
      if (raw) {
        const parsed = JSON.parse(raw);
        if (parsed && parsed.playerId) return parsed;
      }
    } catch (_) {}

    const fresh = {
      playerId: generatePlayerId(),
      name: 'الرايس',
      avatar: 'tarboosh',
      trophies: 0,
      wins: 0,
      losses: 0,
      streak: 0,
      bestStreak: 0
    };
    saveProfile(fresh);
    return fresh;
  }

  function saveProfile(profile) {
    try {
      localStorage.setItem('ronda_player_profile', JSON.stringify(profile));
    } catch (_) {}
  }

  function isNativeCapacitorApp() {
    return !!(window.Capacitor && (window.Capacitor.isNativePlatform ? window.Capacitor.isNativePlatform() : true)) ||
      window.location.protocol === 'capacitor:' ||
      window.location.protocol === 'file:';
  }

  function isStaticHosting() {
    const host = window.location.hostname || '';
    return isNativeCapacitorApp() || host.includes('github.io');
  }

  async function resolveServerUrl() {
    const custom = getCustomServerUrl();
    if (custom) return custom;

    if (window.RONDA_SERVER_URL) {
      return String(window.RONDA_SERVER_URL).replace(/\/+$/, '');
    }

    if (!isStaticHosting()) {
      return window.location.origin;
    }

    // Fetch live server pointer JSON (works in Android APK and on GitHub Pages)
    try {
      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), 3500);
      const res = await fetch(`${REMOTE_CONFIG_URL}?t=${Date.now()}`, {
        signal: controller.signal,
        cache: 'no-store'
      });
      clearTimeout(timeoutId);
      if (res.ok) {
        const data = await res.json();
        if (data && data.serverUrl) {
          discoveredServerUrl = String(data.serverUrl).trim().replace(/\/+$/, '');
          return discoveredServerUrl;
        }
      }
    } catch (_) {}

    return DEFAULT_CLOUD_SERVER_URL;
  }

  function getServerUrl() {
    const custom = getCustomServerUrl();
    if (custom) return custom;
    if (discoveredServerUrl) return discoveredServerUrl;
    if (window.RONDA_SERVER_URL) return String(window.RONDA_SERVER_URL).replace(/\/+$/, '');
    if (isStaticHosting()) return DEFAULT_CLOUD_SERVER_URL;
    return window.location.origin;
  }

  function setCustomServerUrl(url) {
    const clean = String(url || '').trim().replace(/\/+$/, '');
    try {
      if (clean) localStorage.setItem('ronda_server_url', clean);
      else localStorage.removeItem('ronda_server_url');
    } catch (_) {}
    return clean;
  }

  function getCustomServerUrl() {
    try {
      return (localStorage.getItem('ronda_server_url') || '').trim();
    } catch (_) {
      return '';
    }
  }

  window.rondaConfig = {
    ARENAS,
    DEFAULT_CLOUD_SERVER_URL,
    REMOTE_CONFIG_URL,
    getArenaForTrophies,
    loadProfile,
    saveProfile,
    isNativeCapacitorApp,
    resolveServerUrl,
    getServerUrl,
    setCustomServerUrl,
    getCustomServerUrl
  };
})();
