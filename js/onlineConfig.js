/**
 * Moroccan Ronda - Online Server Configuration & Local Player Profile / Arenas
 * Works seamlessly on Web, Local LAN, and inside the Android Capacitor APK.
 */

(function () {
  // Replace this URL after deploying your server to Render / Railway / Fly.io
  // so every installed Android APK connects automatically to your live internet server!
  const DEFAULT_CLOUD_SERVER_URL = '';

  const ARENAS = [
    { id: 1, key: 'cafe',  nameAr: 'القهوة الشعبية',  nameEn: 'Popular Cafe', minTrophies: 0,    color: '#a8b3c4' },
    { id: 2, key: 'jemaa', nameAr: 'ساحة جامع الفنا', nameEn: 'Jemaa El-Fna', minTrophies: 150,  color: '#38bdf8' },
    { id: 3, key: 'riad',  nameAr: 'رياض فاس',        nameEn: 'Riad Fes',     minTrophies: 350,  color: '#22c55e' },
    { id: 4, key: 'bahia', nameAr: 'قصر الباهية',     nameEn: 'Bahia Palace', minTrophies: 700,  color: '#dfb05c' },
    { id: 5, key: 'rayes', nameAr: 'الرايس الأسطوري', nameEn: 'Grand Rayes',  minTrophies: 1200, color: '#f59e0b' }
  ];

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

  function getServerUrl() {
    try {
      const custom = (localStorage.getItem('ronda_server_url') || '').trim();
      if (custom) return custom.replace(/\/+$/, '');
    } catch (_) {}

    if (window.RONDA_SERVER_URL) {
      return String(window.RONDA_SERVER_URL).replace(/\/+$/, '');
    }

    const host = window.location.hostname || '';
    const isGitHubPages = host.includes('github.io');

    if (isNativeCapacitorApp() || isGitHubPages) {
      return DEFAULT_CLOUD_SERVER_URL;
    }

    // Hosted directly on Node/Express (Render, Railway, localhost, or LAN IP)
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
    getArenaForTrophies,
    loadProfile,
    saveProfile,
    isNativeCapacitorApp,
    getServerUrl,
    setCustomServerUrl,
    getCustomServerUrl
  };
})();
