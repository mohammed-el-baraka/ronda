/**
 * Moroccan Ronda - Client Application Logic (v4.0)
 * Online Matchmaking (Clash Royale style), Arenas & Trophies, Leaderboard,
 * Turn Timers, Floating Seat Emotes, Private Rooms (Online/LAN), and Solo Mode.
 */

class RondaClient {
  constructor() {
    this.socket = null;
    this.roomCode = null;
    this.mySeat = -1;
    this.isHost = false;
    this.isSpectator = false;
    this.isSoloMode = false;
    this.isOnlineMatch = false;
    this.isSearching = false;
    this.roomState = null;
    this.onlinePlayersCount = 0;
    this.lastMatchReward = null;
    this.turnTimerInterval = null;
    this.mmTimerInterval = null;
    this.mmStartedAt = 0;
    this.audio = window.rondaAudio;

    this.profile = window.rondaConfig
      ? window.rondaConfig.loadProfile()
      : { playerId: 'guest', name: 'الرايس', avatar: 'tarboosh', trophies: 0, wins: 0, losses: 0, streak: 0, bestStreak: 0 };
    this.selectedAvatar = this.profile.avatar || 'tarboosh';

    this.init();
  }

  init() {
    // Hydrate profile inputs from localStorage
    const nameInput = document.getElementById('player-name-input');
    if (nameInput && this.profile.name) {
      nameInput.value = this.profile.name;
    }
    document.querySelectorAll('.av-pick').forEach(el => {
      el.classList.toggle('selected', el.dataset.avatar === this.selectedAvatar);
    });
    this.renderProfileAndArenaUI();

    // Check URL ?room=XXXX parameter
    const urlParams = new URLSearchParams(window.location.search);
    const queryRoom = urlParams.get('room');
    if (queryRoom) {
      const joinInput = document.getElementById('join-room-code');
      if (joinInput) joinInput.value = queryRoom.toUpperCase();
      this.switchMultiplayerTab('join');
    }

    // Hide web APK download button when already running inside the native Android app
    const apkBtn = document.getElementById('btn-download-apk');
    if (apkBtn && window.rondaConfig && window.rondaConfig.isNativeCapacitorApp()) {
      apkBtn.style.display = 'none';
    }

    this.bindUIEvents();
    this.connectToServer();

    if (window.rulesModalManager) {
      window.rulesModalManager.renderRules('ar');
    }
  }

  getServerUrl() {
    return window.rondaConfig ? window.rondaConfig.getServerUrl() : window.location.origin;
  }

  async connectToServer() {
    if (this.socket) {
      try { this.socket.disconnect(); } catch (_) {}
      this.socket = null;
    }

    const serverUrl = (window.rondaConfig && window.rondaConfig.resolveServerUrl)
      ? await window.rondaConfig.resolveServerUrl()
      : this.getServerUrl();

    const serverInput = document.getElementById('server-url-input');
    if (serverInput && window.rondaConfig) {
      serverInput.value = window.rondaConfig.getCustomServerUrl();
    }

    if (typeof io === 'undefined' || !serverUrl) {
      this.updateConnectionStatusUI(false, 0);
      if (window.lanHelper) window.lanHelper.setOfflineFallback();
      return;
    }

    try {
      this.socket = io(serverUrl, {
        reconnectionAttempts: 5,
        timeout: 6000,
        transports: ['websocket', 'polling']
      });
      this.bindSocketEvents();
    } catch (e) {
      console.warn('Socket initialization failed:', e);
      this.updateConnectionStatusUI(false, 0);
    }

    if (window.lanHelper) {
      const urlParams = new URLSearchParams(window.location.search);
      window.lanHelper.fetchNetworkInfo(urlParams.get('room') || '', serverUrl);
    }
  }

  updateConnectionStatusUI(isOnline, onlinePlayers = 0) {
    this.onlinePlayersCount = onlinePlayers;
    const dot = document.getElementById('online-status-dot');
    const topbarText = document.getElementById('topbar-online-count');
    const bannerPill = document.getElementById('banner-online-pill');
    const modalStatus = document.getElementById('server-conn-status');
    const modalOnline = document.getElementById('server-online-num');

    if (dot) {
      dot.classList.toggle('online', isOnline);
      dot.classList.toggle('offline', !isOnline);
    }
    if (topbarText) {
      topbarText.textContent = isOnline ? `${onlinePlayers} أونلاين` : 'أوفلاين';
    }
    if (bannerPill) {
      bannerPill.textContent = isOnline
        ? `${onlinePlayers} لاعب متصل الآن`
        : 'السيرفر غير متصل — اضبط الرابط';
    }
    if (modalStatus) {
      modalStatus.textContent = isOnline ? 'متصل بالسيرفر' : 'غير متصل';
      modalStatus.className = `status-text ${isOnline ? 'online' : 'offline'}`;
    }
    if (modalOnline) {
      modalOnline.textContent = String(onlinePlayers);
    }
  }

  renderProfileAndArenaUI() {
    if (!window.rondaConfig) return;
    const { current, next, progressPct } = window.rondaConfig.getArenaForTrophies(this.profile.trophies);

    const topbarTrophies = document.getElementById('topbar-trophies');
    if (topbarTrophies) topbarTrophies.textContent = String(this.profile.trophies || 0);

    const arenaName = document.getElementById('profile-arena-name');
    if (arenaName) arenaName.textContent = current.nameAr;

    const trophiesBadge = document.getElementById('profile-trophies-badge');
    if (trophiesBadge) trophiesBadge.textContent = `${this.profile.trophies || 0} كأس`;

    const bar = document.getElementById('profile-arena-bar');
    if (bar) bar.style.width = `${progressPct}%`;

    const statsText = document.getElementById('profile-stats-text');
    if (statsText) {
      statsText.textContent = next
        ? `${this.profile.wins || 0} فوز · التالي ${next.minTrophies}`
        : `${this.profile.wins || 0} فوز · أعلى ساحة`;
    }

    const streakBadge = document.getElementById('profile-streak-badge');
    if (streakBadge) {
      if ((this.profile.streak || 0) >= 2) {
        streakBadge.style.display = 'inline-block';
        streakBadge.textContent = `سلسلة ${this.profile.streak}×`;
      } else {
        streakBadge.style.display = 'none';
      }
    }
  }

  saveLocalProfile() {
    const nameInput = document.getElementById('player-name-input');
    if (nameInput) {
      this.profile.name = (nameInput.value || 'الرايس').trim().slice(0, 16) || 'الرايس';
    }
    this.profile.avatar = this.selectedAvatar;
    if (window.rondaConfig) window.rondaConfig.saveProfile(this.profile);
    this.renderProfileAndArenaUI();
  }

  switchMultiplayerTab(tabName) {
    document.querySelectorAll('.seg-tab').forEach(tab => {
      const isActive = tab.dataset.mpTab === tabName;
      tab.classList.toggle('active', isActive);
      tab.setAttribute('aria-selected', isActive ? 'true' : 'false');
    });
    const createPanel = document.getElementById('mp-panel-create');
    const joinPanel = document.getElementById('mp-panel-join');
    if (createPanel) createPanel.classList.toggle('active', tabName === 'create');
    if (joinPanel) joinPanel.classList.toggle('active', tabName === 'join');
  }

  bindSocketEvents() {
    if (!this.socket) return;

    this.socket.on('connect', () => {
      this.updateConnectionStatusUI(true, Math.max(1, this.onlinePlayersCount));
      this.socket.emit('register_profile', {
        playerId: this.profile.playerId,
        name: this.profile.name,
        avatar: this.selectedAvatar,
        trophies: this.profile.trophies
      }, (res) => {
        if (res && res.success && res.profile) {
          this.profile.trophies = Math.max(this.profile.trophies || 0, res.profile.trophies || 0);
          this.profile.wins = Math.max(this.profile.wins || 0, res.profile.wins || 0);
          this.profile.losses = Math.max(this.profile.losses || 0, res.profile.losses || 0);
          this.profile.streak = res.profile.streak || 0;
          if (window.rondaConfig) window.rondaConfig.saveProfile(this.profile);
          this.renderProfileAndArenaUI();
        }
      });
    });

    this.socket.on('disconnect', () => {
      this.updateConnectionStatusUI(false, 0);
      this.stopMatchmakingUI();
    });

    this.socket.on('connect_error', () => {
      this.updateConnectionStatusUI(false, 0);
    });

    this.socket.on('online_stats', (stats) => {
      this.updateConnectionStatusUI(true, stats?.onlinePlayers || 1);
    });

    this.socket.on('matchmaking_status', (status) => {
      this.updateMatchmakingModal(status.playersFound || 1, status.elapsedSec || 0);
    });

    this.socket.on('match_found', (data) => {
      this.stopMatchmakingUI();
      this.roomCode = data.roomCode;
      this.isOnlineMatch = true;
      this.isSoloMode = false;
      this.lastMatchReward = null;
      if (this.audio) this.audio.playDeclaration('ronda');
      this.showAnnouncement('لقينا الطابلة!', 'ماتش أونلاين مصنف — حظ موفق', 3200);
    });

    this.socket.on('match_rewards', (reward) => {
      this.lastMatchReward = reward;
      this.profile.trophies = reward.trophies;
      this.profile.wins = reward.wins;
      this.profile.losses = reward.losses;
      this.profile.streak = reward.streak;
      if (window.rondaConfig) window.rondaConfig.saveProfile(this.profile);
      this.renderProfileAndArenaUI();

      // Re-render victory modal if already open so trophy gain appears cleanly
      if (this.roomState && this.roomState.gameState && this.roomState.gameState.isMatchOver) {
        this.showVictoryModal(this.roomState.gameState);
      }
    });

    this.socket.on('room_state', (state) => {
      this.handleRoomStateUpdate(state);
    });

    this.socket.on('game_started', () => {
      this.lastMatchReward = null;
      this.showAnnouncement('بدات الروندا', 'الدفوع الأول — الهدف 4 عواد (20 نقطة)');
      if (this.audio) this.audio.playDeal();
    });

    this.socket.on('card_played_action', (data) => {
      this.handleCardPlayedAction(data);
    });

    this.socket.on('player_emote', (data) => {
      this.showSeatEmote(data.seat, data.text, data.emoteId);
    });

    this.socket.on('chat_message', (msg) => {
      this.handleIncomingChat(msg);
    });
  }

  bindUIEvents() {
    // Save name on change
    const nameInput = document.getElementById('player-name-input');
    if (nameInput) {
      nameInput.addEventListener('change', () => this.saveLocalProfile());
    }

    // Segmented Multiplayer Tabs
    document.querySelectorAll('.seg-tab').forEach(tab => {
      tab.addEventListener('click', () => this.switchMultiplayerTab(tab.dataset.mpTab));
    });

    // Leaderboard Tabs
    document.querySelectorAll('.lb-tab').forEach(tab => {
      tab.addEventListener('click', () => {
        document.querySelectorAll('.lb-tab').forEach(t => t.classList.remove('active'));
        tab.classList.add('active');
        const target = tab.dataset.lbTab;
        const pRank = document.getElementById('lb-panel-ranking');
        const pArenas = document.getElementById('lb-panel-arenas');
        if (pRank) pRank.classList.toggle('active', target === 'ranking');
        if (pArenas) pArenas.classList.toggle('active', target === 'arenas');
      });
    });

    // Backdrop & Escape modal close
    document.querySelectorAll('.modal-bg').forEach(bg => {
      bg.addEventListener('click', (e) => {
        if (e.target === bg && !['hand-summary-modal', 'victory-modal', 'matchmaking-modal'].includes(bg.id)) {
          bg.classList.remove('open');
        }
      });
    });

    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        ['rules-modal', 'qr-modal', 'quit-confirm-modal', 'leaderboard-modal', 'server-modal'].forEach(id => this.closeModal(id));
        const chatDrawer = document.getElementById('chat-drawer');
        if (chatDrawer) chatDrawer.classList.remove('open');
        const emoteTray = document.getElementById('emote-tray');
        if (emoteTray) emoteTray.classList.remove('open');
      }
    });

    // Online Quick Match (Clash Royale style)
    const btnQuickMatch = document.getElementById('btn-quick-match');
    if (btnQuickMatch) {
      btnQuickMatch.addEventListener('click', () => this.startQuickMatchmaking());
    }

    const btnMmCancel = document.getElementById('btn-mm-cancel');
    if (btnMmCancel) {
      btnMmCancel.addEventListener('click', () => this.cancelMatchmaking());
    }

    const btnMmFillBots = document.getElementById('btn-mm-fill-bots');
    if (btnMmFillBots) {
      btnMmFillBots.addEventListener('click', () => {
        if (this.socket && this.socket.connected) {
          this.socket.emit('matchmaking_fill_bots');
        }
      });
    }

    // Leaderboard & Arenas open triggers
    ['btn-open-leaderboard', 'btn-open-leaderboard-inline', 'btn-profile-arena'].forEach(id => {
      const el = document.getElementById(id);
      if (el) el.addEventListener('click', () => this.openLeaderboardModal());
    });

    // Server settings modal
    const btnServer = document.getElementById('btn-open-server');
    if (btnServer) {
      btnServer.addEventListener('click', () => this.openModal('server-modal'));
    }

    const btnSaveServer = document.getElementById('btn-save-server');
    if (btnSaveServer) {
      btnSaveServer.addEventListener('click', () => {
        const input = document.getElementById('server-url-input');
        const url = input ? input.value.trim() : '';
        if (window.rondaConfig) window.rondaConfig.setCustomServerUrl(url);
        this.connectToServer();
        this.closeModal('server-modal');
        this.showToast(url ? 'تم حفظ رابط السيرفر وجاري الاتصال...' : 'تم الرجوع للسيرفر الافتراضي');
      });
    }

    const btnResetServer = document.getElementById('btn-reset-server');
    if (btnResetServer) {
      btnResetServer.addEventListener('click', () => {
        const input = document.getElementById('server-url-input');
        if (input) input.value = '';
        if (window.rondaConfig) window.rondaConfig.setCustomServerUrl('');
        this.connectToServer();
        this.closeModal('server-modal');
        this.showToast('تم إعادة ضبط السيرفر للافتراضي');
      });
    }

    // Emote Floating Dock
    const btnEmoteToggle = document.getElementById('btn-emote-toggle');
    const emoteTray = document.getElementById('emote-tray');
    if (btnEmoteToggle && emoteTray) {
      btnEmoteToggle.addEventListener('click', () => {
        emoteTray.classList.toggle('open');
      });
    }

    document.querySelectorAll('.emote-chip').forEach(btn => {
      btn.addEventListener('click', () => {
        const emoteId = btn.dataset.emote || 'ronda';
        const text = btn.dataset.text || btn.textContent;
        if (emoteTray) emoteTray.classList.remove('open');

        if (this.socket && this.socket.connected && !this.isSoloMode) {
          this.socket.emit('send_emote', { emoteId, text });
        } else {
          this.showSeatEmote(0, text, emoteId);
        }
      });
    });

    // Quit Game
    const btnQuit = document.getElementById('btn-quit-game');
    const quitModal = document.getElementById('quit-confirm-modal');
    const btnCancelQuit = document.getElementById('btn-cancel-quit');
    const btnConfirmQuit = document.getElementById('btn-confirm-quit');

    if (btnQuit && quitModal) {
      btnQuit.addEventListener('click', () => quitModal.classList.add('open'));
    }
    if (btnCancelQuit && quitModal) {
      btnCancelQuit.addEventListener('click', () => quitModal.classList.remove('open'));
    }
    if (btnConfirmQuit && quitModal) {
      btnConfirmQuit.addEventListener('click', () => {
        quitModal.classList.remove('open');
        this.leaveCurrentGameToLobby();
      });
    }

    // Victory Home Button
    const btnVictoryHome = document.getElementById('btn-victory-home');
    if (btnVictoryHome) {
      btnVictoryHome.addEventListener('click', () => {
        this.closeModal('victory-modal');
        this.leaveCurrentGameToLobby();
      });
    }

    // Next Hand Button
    const btnNext = document.getElementById('btn-next-hand');
    if (btnNext) {
      btnNext.addEventListener('click', () => {
        this.closeModal('hand-summary-modal');
        if (this.isSoloMode && this.soloGame) {
          this.soloGame.startNewHand();
        } else if (this.socket && this.socket.connected) {
          this.socket.emit('next_hand');
        }
      });
    }

    // Restart Match Button
    const btnRestart = document.getElementById('btn-restart-match');
    if (btnRestart) {
      btnRestart.addEventListener('click', () => {
        this.closeModal('victory-modal');
        if (this.isSoloMode && this.soloGame) {
          this.soloGame.startSoloMatch();
        } else if (this.isOnlineMatch && this.socket && this.socket.connected) {
          this.socket.emit('leave_game');
          this.showLobby();
          this.startQuickMatchmaking();
        } else if (this.socket && this.socket.connected) {
          this.socket.emit('restart_match');
        }
      });
    }

    // Solo Mode Button
    const btnSolo = document.getElementById('btn-start-solo');
    if (btnSolo) {
      btnSolo.addEventListener('click', () => {
        this.saveLocalProfile();
        const lobbyView = document.getElementById('lobby-view');
        const gameView = document.getElementById('game-view');
        if (lobbyView) lobbyView.style.display = 'none';
        if (gameView) gameView.style.display = 'flex';
        this.isOnlineMatch = false;
        this.lastMatchReward = null;

        this.soloGame = new window.SoloRondaGame(this, {
          playerName: this.profile.name,
          playerAvatar: this.selectedAvatar
        });
        this.soloGame.startSoloMatch();
        this.showAnnouncement('لعب فردي', 'الدفوع الأول — حظ موفق ضد 3 بوتات', 3400);
      });
    }

    // Avatar Picker
    document.querySelectorAll('.av-pick').forEach(el => {
      el.addEventListener('click', () => {
        document.querySelectorAll('.av-pick').forEach(a => a.classList.remove('selected'));
        el.classList.add('selected');
        this.selectedAvatar = el.dataset.avatar;
        this.saveLocalProfile();
      });
    });

    // Private Room Buttons
    const btnCreate = document.getElementById('btn-create-room');
    if (btnCreate) btnCreate.addEventListener('click', () => this.handleCreateRoom());

    const btnJoin = document.getElementById('btn-join-room');
    if (btnJoin) btnJoin.addEventListener('click', () => this.handleJoinRoom());

    const joinInput = document.getElementById('join-room-code');
    if (joinInput) {
      joinInput.addEventListener('keypress', (e) => {
        if (e.key === 'Enter') this.handleJoinRoom();
      });
    }

    const btnFillBots = document.getElementById('btn-fill-bots');
    if (btnFillBots) {
      btnFillBots.addEventListener('click', () => {
        if (this.socket) this.socket.emit('fill_bots');
      });
    }

    const btnStart = document.getElementById('btn-start-game');
    if (btnStart) {
      btnStart.addEventListener('click', () => {
        if (this.socket) this.socket.emit('start_game');
      });
    }

    const btnAudio = document.getElementById('btn-toggle-audio');
    if (btnAudio) {
      btnAudio.addEventListener('click', () => {
        const isMuted = this.audio.toggleMute();
        btnAudio.classList.toggle('active', !isMuted);
        btnAudio.innerHTML = isMuted
          ? `<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><line x1="23" y1="9" x2="17" y2="15"/><line x1="17" y1="9" x2="23" y2="15"/></svg><span class="nav-label">كتم</span>`
          : `<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"/><path d="M15.54 8.46a5 5 0 0 1 0 7.07"/><path d="M19.07 4.93a10 10 0 0 1 0 14.14"/></svg><span class="nav-label">صوت</span>`;
      });
    }

    const btnRules = document.getElementById('btn-open-rules');
    if (btnRules) btnRules.addEventListener('click', () => this.openModal('rules-modal'));

    const btnQR = document.getElementById('btn-open-qr');
    if (btnQR) btnQR.addEventListener('click', () => this.openQRModal());

    const btnCopyLink = document.getElementById('btn-copy-link');
    if (btnCopyLink) {
      btnCopyLink.addEventListener('click', () => {
        if (window.lanHelper) window.lanHelper.copyJoinUrl();
      });
    }

    document.querySelectorAll('.rules-tab').forEach(btn => {
      btn.addEventListener('click', () => {
        document.querySelectorAll('.rules-tab').forEach(t => t.classList.remove('active'));
        btn.classList.add('active');
        if (window.rulesModalManager) {
          window.rulesModalManager.renderRules(btn.dataset.lang);
        }
      });
    });

    const btnChatToggle = document.getElementById('btn-toggle-chat');
    const chatDrawer = document.getElementById('chat-drawer');
    if (btnChatToggle && chatDrawer) {
      btnChatToggle.addEventListener('click', () => chatDrawer.classList.toggle('open'));
    }

    const chatInput = document.getElementById('chat-input-field');
    const btnSendChat = document.getElementById('btn-send-chat');
    const sendChatPayload = (text, reaction = null) => {
      if (!text) return;
      if (this.socket && this.socket.connected && !this.isSoloMode) {
        this.socket.emit('send_chat', { text, reaction });
      } else {
        this.handleIncomingChat({ senderName: this.profile.name || 'أنت', text });
      }
      if (reaction === 'tea' && this.audio) this.audio.playTeaClink();
    };

    const doSend = () => {
      const text = (chatInput?.value || '').trim();
      if (text) {
        sendChatPayload(text);
        chatInput.value = '';
      }
    };

    if (btnSendChat) btnSendChat.addEventListener('click', doSend);
    if (chatInput) {
      chatInput.addEventListener('keypress', (e) => {
        if (e.key === 'Enter') doSend();
      });
    }

    document.querySelectorAll('.btn-darija-chip').forEach(btn => {
      btn.addEventListener('click', () => {
        sendChatPayload(btn.dataset.text || btn.textContent, btn.dataset.reaction || null);
      });
    });
  }

  openQRModal() {
    if (window.lanHelper) {
      window.lanHelper.fetchNetworkInfo(this.roomCode || '', this.getServerUrl());
    }
    this.openModal('qr-modal');
  }

  leaveCurrentGameToLobby() {
    this.stopTurnTimer();
    if (this.isSoloMode) {
      this.isSoloMode = false;
      if (this.soloGame) this.soloGame.active = false;
      this.showLobby();
    } else {
      if (this.socket && this.socket.connected) {
        this.socket.emit('leave_game');
      }
      this.showLobby();
    }
  }

  /* =========== ONLINE QUICK MATCHMAKING =========== */
  startQuickMatchmaking() {
    this.saveLocalProfile();

    if (!this.socket || !this.socket.connected) {
      this.showToast('اضبط رابط السيرفر أونلاين أولاً أو العب فردي بدون أنترنت');
      this.openModal('server-modal');
      return;
    }

    this.isSearching = true;
    this.mmStartedAt = Date.now();

    const arenaInfo = window.rondaConfig
      ? window.rondaConfig.getArenaForTrophies(this.profile.trophies)
      : { current: { nameAr: 'القهوة الشعبية' } };
    const subEl = document.getElementById('mm-arena-subtitle');
    if (subEl) subEl.textContent = `الساحة: ${arenaInfo.current.nameAr} (${this.profile.trophies || 0} كأس)`;

    this.updateMatchmakingModal(1, 0);
    this.openModal('matchmaking-modal');

    if (this.mmTimerInterval) clearInterval(this.mmTimerInterval);
    this.mmTimerInterval = setInterval(() => {
      if (!this.isSearching) return;
      const elapsed = Math.floor((Date.now() - this.mmStartedAt) / 1000);
      const timerEl = document.getElementById('mm-timer-text');
      if (timerEl) {
        const mins = String(Math.floor(elapsed / 60)).padStart(2, '0');
        const secs = String(elapsed % 60).padStart(2, '0');
        timerEl.textContent = `${mins}:${secs}`;
      }
    }, 500);

    this.socket.emit('join_matchmaking', {
      playerId: this.profile.playerId,
      playerName: this.profile.name,
      playerAvatar: this.selectedAvatar,
      trophies: this.profile.trophies
    }, (res) => {
      if (!res || !res.success) {
        this.stopMatchmakingUI();
        this.showToast('تعذر الدخول للبحث: ' + (res?.error || 'خطأ'));
      } else if (!res.matchedImmediately) {
        this.updateMatchmakingModal(res.playersFound || 1, 0);
      }
    });
  }

  updateMatchmakingModal(playersFound, elapsedSec) {
    const slots = document.querySelectorAll('#mm-slots-row .mm-slot');
    slots.forEach((slot, idx) => {
      slot.classList.toggle('filled', idx < playersFound);
    });
    const textEl = document.getElementById('mm-players-text');
    if (textEl) textEl.textContent = `${playersFound} / 4 لاعبين جاهزين`;
    if (typeof elapsedSec === 'number') {
      const timerEl = document.getElementById('mm-timer-text');
      if (timerEl) {
        const mins = String(Math.floor(elapsedSec / 60)).padStart(2, '0');
        const secs = String(elapsedSec % 60).padStart(2, '0');
        timerEl.textContent = `${mins}:${secs}`;
      }
    }
  }

  cancelMatchmaking() {
    if (this.socket && this.socket.connected) {
      this.socket.emit('cancel_matchmaking');
    }
    this.stopMatchmakingUI();
  }

  stopMatchmakingUI() {
    this.isSearching = false;
    if (this.mmTimerInterval) {
      clearInterval(this.mmTimerInterval);
      this.mmTimerInterval = null;
    }
    this.closeModal('matchmaking-modal');
  }

  /* =========== LEADERBOARD & ARENAS ROADMAP =========== */
  openLeaderboardModal() {
    this.renderArenasRoadmap();
    this.openModal('leaderboard-modal');

    const listEl = document.getElementById('leaderboard-list');
    if (listEl) listEl.innerHTML = '<div class="lb-empty">جاري تحميل الترتيب...</div>';

    if (this.socket && this.socket.connected) {
      this.socket.emit('get_leaderboard', { playerId: this.profile.playerId }, (data) => {
        this.renderLeaderboardData(data);
      });
    } else {
      const serverUrl = this.getServerUrl();
      if (serverUrl) {
        fetch(`${serverUrl}/api/leaderboard?playerId=${encodeURIComponent(this.profile.playerId)}`)
          .then(r => r.json())
          .then(data => this.renderLeaderboardData(data))
          .catch(() => this.renderLeaderboardOfflineFallback());
      } else {
        this.renderLeaderboardOfflineFallback();
      }
    }
  }

  renderLeaderboardOfflineFallback() {
    const listEl = document.getElementById('leaderboard-list');
    if (!listEl) return;
    const arenaInfo = window.rondaConfig
      ? window.rondaConfig.getArenaForTrophies(this.profile.trophies)
      : { current: { nameAr: 'القهوة الشعبية' } };

    listEl.innerHTML = `
      <div class="lb-row is-me">
        <div class="lb-left">
          <span class="lb-rank top-1">1</span>
          <div>
            <div class="lb-player-name">${this.profile.name} (أنت)</div>
            <div class="lb-player-sub">${arenaInfo.current.nameAr} · ${this.profile.wins || 0} فوز</div>
          </div>
        </div>
        <span class="lb-trophies">${this.profile.trophies || 0} 🏆</span>
      </div>
      <div class="lb-empty">اتصل بالسيرفر أونلاين لمشاهدة ترتيب جميع اللاعبين حول العالم.</div>
    `;
  }

  renderLeaderboardData(data) {
    const listEl = document.getElementById('leaderboard-list');
    if (!listEl) return;

    const top = (data && data.top) || [];
    if (top.length === 0) {
      this.renderLeaderboardOfflineFallback();
      return;
    }

    listEl.innerHTML = top.map(player => {
      const isMe = player.id === this.profile.playerId;
      const rankClass = player.rank === 1 ? 'top-1' : player.rank === 2 ? 'top-2' : player.rank === 3 ? 'top-3' : '';
      return `
        <div class="lb-row ${isMe ? 'is-me' : ''}">
          <div class="lb-left">
            <span class="lb-rank ${rankClass}">${player.rank}</span>
            <div>
              <div class="lb-player-name">${player.name}${isMe ? ' (أنت)' : ''}</div>
              <div class="lb-player-sub">${player.arena?.nameAr || ''} · ${player.wins || 0} فوز</div>
            </div>
          </div>
          <span class="lb-trophies">${player.trophies || 0} 🏆</span>
        </div>
      `;
    }).join('');
  }

  renderArenasRoadmap() {
    const container = document.getElementById('arenas-roadmap');
    if (!container || !window.rondaConfig) return;
    const { current } = window.rondaConfig.getArenaForTrophies(this.profile.trophies);

    container.innerHTML = window.rondaConfig.ARENAS.map(arena => {
      const isCurrent = arena.id === current.id;
      const isLocked = (this.profile.trophies || 0) < arena.minTrophies;
      return `
        <div class="arena-road-card ${isCurrent ? 'current' : ''} ${isLocked ? 'locked' : ''}">
          <div>
            <div class="arena-road-title">الساحة ${arena.id}: ${arena.nameAr}</div>
            <div class="arena-road-sub">${arena.nameEn} ${isCurrent ? '· ساحتك الحالية' : isLocked ? '· مقفلة' : '· مفتوحة'}</div>
          </div>
          <span class="arena-road-req">${arena.minTrophies}+ 🏆</span>
        </div>
      `;
    }).join('');
  }

  /* =========== PRIVATE ROOMS =========== */
  handleCreateRoom() {
    this.saveLocalProfile();

    if (!this.socket || !this.socket.connected) {
      this.showToast('اضبط رابط السيرفر أونلاين أولاً أو شغّل السيرفر محلياً');
      this.openModal('server-modal');
      return;
    }

    this.isOnlineMatch = false;
    this.lastMatchReward = null;

    this.socket.emit('create_room', {
      playerId: this.profile.playerId,
      playerName: this.profile.name,
      playerAvatar: this.selectedAvatar,
      trophies: this.profile.trophies,
      targetScore: 41,
      mode: '2v2'
    }, (res) => {
      if (res && res.success) {
        this.roomCode = res.roomCode;
        if (window.history.pushState && window.location.protocol.startsWith('http')) {
          const newUrl = `${window.location.protocol}//${window.location.host}${window.location.pathname}?room=${this.roomCode}`;
          window.history.pushState({ path: newUrl }, '', newUrl);
        }
        if (window.lanHelper) window.lanHelper.fetchNetworkInfo(this.roomCode, this.getServerUrl());
      } else {
        this.showToast('تعذر إنشاء الغرفة: ' + (res?.error || 'خطأ غير معروف'));
      }
    });
  }

  handleJoinRoom() {
    this.saveLocalProfile();
    const codeInput = document.getElementById('join-room-code');
    const roomCode = (codeInput?.value || '').trim().toUpperCase();

    if (!roomCode) {
      this.showToast('يرجى إدخال رمز الغرفة أولاً');
      if (codeInput) codeInput.focus();
      return;
    }

    if (!this.socket || !this.socket.connected) {
      this.showToast('اضبط رابط السيرفر أونلاين أولاً أو شغّل السيرفر محلياً');
      this.openModal('server-modal');
      return;
    }

    this.isOnlineMatch = false;
    this.lastMatchReward = null;

    this.socket.emit('join_room', {
      roomCode,
      playerId: this.profile.playerId,
      playerName: this.profile.name,
      playerAvatar: this.selectedAvatar,
      trophies: this.profile.trophies
    }, (res) => {
      if (res && res.success) {
        this.roomCode = res.roomCode;
        if (window.history.pushState && window.location.protocol.startsWith('http')) {
          const newUrl = `${window.location.protocol}//${window.location.host}${window.location.pathname}?room=${this.roomCode}`;
          window.history.pushState({ path: newUrl }, '', newUrl);
        }
        if (window.lanHelper) window.lanHelper.fetchNetworkInfo(this.roomCode, this.getServerUrl());
      } else {
        this.showToast('تعذر الانضمام: ' + (res?.error || 'رمز غير صحيح أو الغرفة ممتلئة'));
      }
    });
  }

  handleRoomStateUpdate(state) {
    this.roomState = state;
    this.mySeat = state.viewer.seat;
    this.isHost = state.viewer.isHost;
    this.isSpectator = state.viewer.isSpectator;
    this.isOnlineMatch = !!state.isOnlineMatch;

    const lobbyView = document.getElementById('lobby-view');
    const roomLobbyView = document.getElementById('room-lobby-view');
    const gameView = document.getElementById('game-view');
    const btnQuit = document.getElementById('btn-quit-game');

    if (state.status === 'LOBBY') {
      if (lobbyView) lobbyView.style.display = 'none';
      if (roomLobbyView) roomLobbyView.style.display = 'flex';
      if (gameView) gameView.style.display = 'none';
      if (btnQuit) btnQuit.style.display = 'inline-flex';
      this.stopTurnTimer();
      this.renderRoomLobby(state);
    } else if (state.status === 'PLAYING') {
      if (lobbyView) lobbyView.style.display = 'none';
      if (roomLobbyView) roomLobbyView.style.display = 'none';
      if (gameView) gameView.style.display = 'flex';
      if (btnQuit) btnQuit.style.display = 'inline-flex';
      this.renderGameTable(state);
    }
  }

  showLobby() {
    this.stopTurnTimer();
    const lobbyView = document.getElementById('lobby-view');
    const roomLobbyView = document.getElementById('room-lobby-view');
    const gameView = document.getElementById('game-view');
    const btnQuit = document.getElementById('btn-quit-game');
    if (lobbyView) lobbyView.style.display = 'flex';
    if (roomLobbyView) roomLobbyView.style.display = 'none';
    if (gameView) gameView.style.display = 'none';
    if (btnQuit) btnQuit.style.display = 'none';
    this.roomCode = null;
    this.roomState = null;
    this.isSoloMode = false;
    this.isOnlineMatch = false;
    this.currentDealRoundTrack = null;
    if (window.location.protocol.startsWith('http')) {
      window.history.replaceState({}, document.title, window.location.pathname);
    }
    this.renderProfileAndArenaUI();
  }

  renderRoomLobby(state) {
    const codeEl = document.getElementById('lobby-room-code');
    if (codeEl) codeEl.textContent = state.code;

    const seatsContainer = document.getElementById('lobby-seats-container');
    if (!seatsContainer) return;

    seatsContainer.innerHTML = state.seats.map(slot => {
      const isOcc = !!slot.player;
      const p = slot.player;
      const isMe = this.mySeat === slot.seat;
      const teamClass = slot.team === 0 ? 'team-0' : 'team-1';

      return `
        <div class="seat-slot ${teamClass} ${isOcc ? 'occupied' : 'empty'}">
          <div class="seat-player-info">
            <div class="seat-avatar">${isOcc ? this.getAvatarSVG(p.avatar) : '—'}</div>
            <div class="seat-details">
              <div class="seat-name">${isOcc ? p.name : 'مقعد فارغ'} ${isMe ? '<span class="seat-me-tag">(أنت)</span>' : ''}</div>
              <div class="seat-role">${slot.labelAr} · ${slot.team === 0 ? 'فرقة 1 (الذهبي)' : 'فرقة 2 (الأزرق)'}</div>
            </div>
          </div>
          <div class="seat-actions">
            ${!isOcc && this.mySeat !== slot.seat ? `
              <button type="button" class="btn-secondary" onclick="window.rondaClient.switchSeat(${slot.seat})">الجلوس</button>
            ` : ''}
            ${isOcc && p.isBot && this.isHost ? `
              <button type="button" class="btn-secondary" onclick="window.rondaClient.removeBot(${slot.seat})" style="color:#fca5a5">إزالة</button>
            ` : ''}
          </div>
        </div>
      `;
    }).join('');

    const btnStart = document.getElementById('btn-start-game');
    const allFilled = state.seats.every(s => s.player !== null);
    if (btnStart) {
      btnStart.style.display = this.isHost ? 'inline-flex' : 'none';
      btnStart.disabled = !allFilled;
    }

    const btnFillBots = document.getElementById('btn-fill-bots');
    if (btnFillBots) {
      btnFillBots.style.display = this.isHost ? 'inline-flex' : 'none';
    }
  }

  switchSeat(seatIndex) {
    if (this.socket) this.socket.emit('switch_seat', { targetSeat: seatIndex });
  }

  removeBot(seatIndex) {
    if (this.socket) this.socket.emit('remove_bot', { seat: seatIndex });
  }

  /* =========== GAME TABLE RENDERING =========== */
  renderGameTable(state) {
    const gs = state.gameState;
    if (!gs) return;

    const btnQuit = document.getElementById('btn-quit-game');
    if (btnQuit) btnQuit.style.display = 'inline-flex';

    // 1. Score Trays
    this.renderTeamScoreTray('team0-score-tray', gs.teamScoreBreakdown[0], 0);
    this.renderTeamScoreTray('team1-score-tray', gs.teamScoreBreakdown[1], 1);

    // 2. Dfo3 & Deal Info
    const dfo3Text = gs.currentDfo3 === 1
      ? 'الدفوع 1 · الهدف 20'
      : 'الدفوع 2 · الهدف 41';
    const dfo3Badge = document.getElementById('dfo3-badge-display');
    if (dfo3Badge) dfo3Badge.textContent = dfo3Text;

    const cardsInDeal = gs.handDealRound === 1 ? 4 : 3;
    const dealRoundEl = document.getElementById('deal-round-display');
    if (dealRoundEl) {
      const modeTag = state.isOnlineMatch ? 'مصنف أونلاين · ' : '';
      dealRoundEl.textContent = `${modeTag}التفريقة ${gs.handDealRound}/3 (${cardsInDeal} أوراق) · يد #${gs.handNumber}`;
    }

    // Deal animation & automatic declarations
    if (this.currentDealRoundTrack !== gs.handDealRound && gs.state === 'PLAYING') {
      this.currentDealRoundTrack = gs.handDealRound;
      this.triggerTafri9aDealAnimation(gs.handDealRound);

      const dealDuration = (cardsInDeal * 4 * 240) + 900;
      if (gs.currentDealDeclarations && gs.currentDealDeclarations.length > 0) {
        setTimeout(() => {
          gs.currentDealDeclarations.forEach((decl, idx) => {
            setTimeout(() => {
              this.showAnnouncement(decl.title, decl.subtitle, 3600);
              if (this.audio) this.audio.playDeclaration(decl.type === 'tringa' || decl.type === 'quarteto' ? 'tringa' : 'ronda');
            }, idx * 3800);
          });
        }, dealDuration);
      }
    }

    // 3. Map seats relative to viewer
    const viewerSeat = this.mySeat >= 0 ? this.mySeat : 0;
    const posNorth = (viewerSeat + 2) % 4;
    const posEast = (viewerSeat + 1) % 4;
    const posWest = (viewerSeat + 3) % 4;
    const posSouth = viewerSeat;

    const showTrophies = !!state.isOnlineMatch;
    this.renderPlayerSeat('seat-south', gs.players[posSouth], posSouth === gs.currentTurn, posSouth === gs.dealerIndex, true, showTrophies, state.turnDeadline);
    this.renderPlayerSeat('seat-north', gs.players[posNorth], posNorth === gs.currentTurn, posNorth === gs.dealerIndex, false, showTrophies, state.turnDeadline);
    this.renderPlayerSeat('seat-east', gs.players[posEast], posEast === gs.currentTurn, posEast === gs.dealerIndex, false, showTrophies, state.turnDeadline);
    this.renderPlayerSeat('seat-west', gs.players[posWest], posWest === gs.currentTurn, posWest === gs.dealerIndex, false, showTrophies, state.turnDeadline);

    // Start live turn countdown bar if online timer active
    this.syncTurnTimer(state.turnDeadline, state.turnDurationMs || 20000);

    // 4. Render My Hand (South)
    const myPlayer = gs.players[posSouth];
    const isMyTurn = (posSouth === gs.currentTurn) && (gs.state === 'PLAYING');
    this.setTurnHint(isMyTurn);

    const myHandContainer = document.getElementById('my-hand-container');
    if (myHandContainer && myPlayer && myPlayer.hand) {
      myHandContainer.innerHTML = myPlayer.hand.map(card => {
        return this.renderCardHTML(card, isMyTurn);
      }).join('');

      myHandContainer.querySelectorAll('.ronda-card.is-playable').forEach(cardEl => {
        const cardId = cardEl.dataset.cardId;
        const cardRank = parseInt(cardEl.dataset.rank, 10);

        cardEl.addEventListener('click', () => this.playCard(cardId));
        cardEl.addEventListener('mouseenter', () => this.previewCaptures(cardRank, gs.table));
        cardEl.addEventListener('mouseleave', () => this.clearCaptureHighlights());
      });
    }

    // 5. Render Table Cards
    const tableContainer = document.getElementById('table-cards-grid');
    if (tableContainer) {
      tableContainer.innerHTML = gs.table.map(card => this.renderCardHTML(card, false)).join('');
    }

    // 6. Update Deck Pile Count
    const deckCountEl = document.getElementById('table-deck-count');
    if (deckCountEl) deckCountEl.textContent = `${gs.deckCount} ورقة`;

    // 7. Modals
    if (gs.state === 'ROUND_OVER' && !gs.isMatchOver) {
      this.showHandSummaryModal(gs);
    } else if (gs.state === 'PLAYING') {
      this.closeModal('hand-summary-modal');
    }

    if (gs.isMatchOver) {
      this.closeModal('hand-summary-modal');
      this.showVictoryModal(gs);
    }
  }

  syncTurnTimer(deadline, durationMs) {
    this.stopTurnTimer();
    if (!deadline) return;

    const updateBar = () => {
      const fill = document.querySelector('.player-pod.active-turn .turn-timer-fill');
      if (!fill) return;
      const remaining = Math.max(0, deadline - Date.now());
      const pct = Math.min(100, (remaining / durationMs) * 100);
      fill.style.width = `${pct}%`;
      fill.classList.toggle('urgent', remaining <= 5500);
    };

    updateBar();
    this.turnTimerInterval = setInterval(updateBar, 200);
  }

  stopTurnTimer() {
    if (this.turnTimerInterval) {
      clearInterval(this.turnTimerInterval);
      this.turnTimerInterval = null;
    }
  }

  showSeatEmote(seatIndex, text, emoteId) {
    const viewerSeat = this.isSoloMode ? 0 : (this.mySeat >= 0 ? this.mySeat : 0);
    const rel = (seatIndex - viewerSeat + 4) % 4;
    const seatIds = ['seat-south', 'seat-east', 'seat-north', 'seat-west'];
    const seatEl = document.getElementById(seatIds[rel]);
    if (!seatEl) return;

    const bubble = document.createElement('div');
    bubble.className = 'seat-emote-bubble';
    bubble.textContent = text;
    seatEl.appendChild(bubble);

    if (this.audio) {
      if (emoteId === 'tea') this.audio.playTeaClink();
      else this.audio.playCardSnap();
    }

    setTimeout(() => {
      if (bubble.parentNode) bubble.parentNode.removeChild(bubble);
    }, 2650);
  }

  setTurnHint(isMyTurn) {
    const hint = document.getElementById('turn-hint-pill');
    if (hint) hint.style.display = isMyTurn ? 'inline-flex' : 'none';
  }

  renderTeamScoreTray(containerId, scoreData, teamIdx) {
    const container = document.getElementById(containerId);
    if (!container || !scoreData) return;

    const { ouds, hajrat, total } = scoreData;

    let oudsHTML = '';
    for (let i = 0; i < Math.min(ouds, 8); i++) {
      oudsHTML += `<span class="oud-stick" title="عود (5 نقط)"></span>`;
    }

    let hajratHTML = '';
    for (let i = 0; i < hajrat; i++) {
      hajratHTML += `<span class="hajra-dot" title="حجرة (1 نقطة)"></span>`;
    }

    const teamLabel = teamIdx === 0 ? 'فرقة 1' : 'فرقة 2';

    container.innerHTML = `
      <span class="pod-badge">${teamLabel}</span>
      <div class="pod-counters">
        <div class="counter-group" title="${ouds} عواد">
          <span class="counter-label">عواد</span>
          <div class="sticks-row">${oudsHTML || '<span class="counter-label">0</span>'}</div>
        </div>
        <div class="counter-group" title="${hajrat} حجرات">
          <span class="counter-label">حجر</span>
          <div class="sticks-row">${hajratHTML || '<span class="counter-label">0</span>'}</div>
        </div>
      </div>
      <span class="pod-total">${total}</span>
    `;
  }

  renderPlayerSeat(containerId, player, isCurrentTurn, isDealer, isSouth, showTrophies = false, turnDeadline = null) {
    const container = document.getElementById(containerId);
    if (!container || !player) return;

    const teamClass = player.team === 0 ? 'tm-0' : 'tm-1';
    const avatarSVG = this.getAvatarSVG(player.avatar);
    const trophyPill = showTrophies ? `<span class="p-trophies">${player.trophies || 0}🏆</span>` : '';
    const timerBar = (isCurrentTurn && turnDeadline)
      ? '<div class="turn-timer-track"><div class="turn-timer-fill"></div></div>'
      : '';

    const podHTML = `
      <div class="player-pod ${teamClass} ${isCurrentTurn ? 'active-turn' : ''}" data-seat="${player.seat}">
        <span class="p-avatar">${avatarSVG}</span>
        <span class="p-name">${player.name}</span>
        ${trophyPill}
        ${isDealer ? '<span class="p-dealer" title="الموزع">D</span>' : ''}
        ${timerBar}
      </div>
    `;

    if (isSouth) {
      const tagEl = container.querySelector('.player-tag-container');
      if (tagEl) tagEl.innerHTML = podHTML;
    } else {
      const count = player.cardsInHandCount || 0;
      let cardsBackHTML = '';
      for (let i = 0; i < count; i++) {
        cardsBackHTML += `
          <div class="ronda-card card-back">
            <img src="images/cards/card_back.png" class="ronda-card-img" alt="">
          </div>
        `;
      }
      container.innerHTML = `
        ${podHTML}
        <div class="opp-fan">${cardsBackHTML}</div>
      `;
    }
  }

  getAvatarSVG(avatar) {
    const icons = {
      tarboosh: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 18h18M5 18l2-10 5 4 5-4 2 10"/></svg>',
      fez:      '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 2l2.6 6.4L21 9.3l-5 4.4 1.5 6.5L12 16.8l-5.5 3.4L8 13.7 3 9.3l6.4-.9L12 2z"/></svg>',
      djellaba: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 3l7 3v6c0 4.5-3 7.8-7 9-4-1.2-7-4.5-7-9V6l7-3z"/></svg>',
      tea:      '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17 8h1a4 4 0 0 1 0 8h-1M3 8h14v9a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4V8zM6 2v3M10 2v3M14 2v3"/></svg>',
      sheikh:   '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="8"/><path d="M12 7v10M7 12h10"/></svg>',
      mustache: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 12.8A9 9 0 1 1 11.2 3 7 7 0 0 0 21 12.8z"/></svg>'
    };
    return icons[avatar] || icons.tarboosh;
  }

  triggerUnoPlayAnimation(playerSeat, playerName, card) {
    const container = document.getElementById('flying-cards-container');
    if (!container || !card) return;

    let flyClass = 'flight-south';
    if (playerSeat === 1) flyClass = 'flight-east';
    if (playerSeat === 2) flyClass = 'flight-north';
    if (playerSeat === 3) flyClass = 'flight-west';

    const overlay = document.createElement('div');
    overlay.className = `flight-wrap ${flyClass}`;
    overlay.innerHTML = `
      <div class="flight-badge">${playerName}</div>
      <div class="ronda-card" style="width:var(--card-w);height:var(--card-h);">
        <img src="images/cards/${card.suit}_${card.rank}.png" class="ronda-card-img" alt="${card.suit} ${card.rank}">
      </div>
    `;

    container.appendChild(overlay);
    if (this.audio) this.audio.playCardSnap();

    setTimeout(() => {
      if (overlay.parentNode) overlay.parentNode.removeChild(overlay);
    }, 1400);
  }

  triggerTafri9aDealAnimation(dealRound) {
    const seats = ['south', 'east', 'north', 'west'];
    const container = document.getElementById('flying-cards-container');
    if (!container) return;

    const cardsPerPlayer = dealRound === 1 ? 4 : 3;
    let cardCount = 0;

    for (let c = 0; c < cardsPerPlayer; c++) {
      for (let s = 0; s < 4; s++) {
        const seatName = seats[s];
        const delay = cardCount * 240;
        cardCount++;

        setTimeout(() => {
          const cardEl = document.createElement('div');
          cardEl.className = `ronda-card card-back deal-card deal-to-${seatName}`;
          cardEl.innerHTML = `<img src="images/cards/card_back.png" class="ronda-card-img" alt="">`;
          container.appendChild(cardEl);
          requestAnimationFrame(() => { cardEl.style.opacity = '1'; });
          if (this.audio) this.audio.playDeal();
          setTimeout(() => {
            if (cardEl.parentNode) cardEl.parentNode.removeChild(cardEl);
          }, 820);
        }, delay);
      }
    }
  }

  renderCardHTML(card, isPlayable = false) {
    if (!card) return '';
    return `
      <div class="ronda-card ${isPlayable ? 'is-playable' : ''}"
           data-card-id="${card.id}"
           data-rank="${card.rank}"
           data-suit="${card.suit}">
        <img src="images/cards/${card.suit}_${card.rank}.png" class="ronda-card-img" alt="${card.suit} ${card.rank}" loading="eager">
      </div>
    `;
  }

  playCard(cardId) {
    if (this.audio) this.audio.playCardSnap();
    if (navigator.vibrate) navigator.vibrate(40);
    if (this.socket) this.socket.emit('play_card', { cardId });
  }

  previewCaptures(playedRank, tableCards = null) {
    const table = tableCards || (this.roomState && this.roomState.gameState ? this.roomState.gameState.table : null);
    if (!table) return;

    const matching = table.filter(c => c.rank === playedRank);
    if (matching.length === 0) return;

    const capturedIds = new Set(matching.map(c => c.id));
    let curRank = playedRank;

    const ranksOrder = [1, 2, 3, 4, 5, 6, 7, 10, 11, 12];
    while (true) {
      const idx = ranksOrder.indexOf(curRank);
      if (idx === -1 || idx === ranksOrder.length - 1) break;
      const nextRank = ranksOrder[idx + 1];
      const nextCards = table.filter(c => c.rank === nextRank);
      if (nextCards.length > 0) {
        nextCards.forEach(c => capturedIds.add(c.id));
        curRank = nextRank;
      } else {
        break;
      }
    }

    document.querySelectorAll('#table-cards-grid .ronda-card').forEach(el => {
      if (capturedIds.has(el.dataset.cardId)) {
        el.classList.add('highlight-capture');
      }
    });
  }

  clearCaptureHighlights() {
    document.querySelectorAll('#table-cards-grid .ronda-card').forEach(el => {
      el.classList.remove('highlight-capture');
    });
  }

  handleCardPlayedAction(data) {
    const { playerIndex, card, result } = data;
    const playerName = this.roomState ? this.roomState.gameState.players[playerIndex]?.name : 'لاعب';

    if (card) {
      const viewerSeat = this.mySeat >= 0 ? this.mySeat : 0;
      const relativeSeat = (playerIndex - viewerSeat + 4) % 4;
      this.triggerUnoPlayAnimation(relativeSeat, playerName, card);
    }

    if (result && result.captured) {
      if (result.hitType === '9A3A_12') {
        this.showAnnouncement('القاعة بالشيخ!', `${playerName} ربح عود كامل (+5 نقط)`, 4000);
        if (this.audio) this.audio.playDeclaration('tringa');
      } else if (result.hitType === 'DARB') {
        this.showAnnouncement('ضربة!', `${playerName} جاب حجرة (+1)`, 3200);
        if (this.audio) this.audio.playDarb();
      } else if (result.hitType === 'KHLIS') {
        this.showAnnouncement('خلاص!', `${playerName} ربح عود كامل (+5 نقط)`, 3800);
        if (this.audio) this.audio.playKhlis();
      } else if (result.hitType === 'ZID_KHLIS') {
        this.showAnnouncement('زيد خلص!', `${playerName} ربح 2 عواد (+10 نقط)`, 3800);
        if (this.audio) this.audio.playKhlis();
      } else if (result.hitType === 'BASTA') {
        this.showAnnouncement('باستا!', `${playerName} ربح 3 عواد (+15 نقطة)`, 3800);
        if (this.audio) this.audio.playKhlis();
      } else if (result.isMissa) {
        this.showAnnouncement('ميسة!', `${playerName} مسح الطابلة كاملة (+1 حجرة)`, 3200);
        if (this.audio) this.audio.playMissa();
      } else {
        if (this.audio) this.audio.playCapture();
      }
    } else {
      if (this.audio) this.audio.playCardSnap();
    }
  }

  showAnnouncement(title, subtitle, duration = 3600) {
    const banner = document.getElementById('announcement-banner');
    const titleEl = document.getElementById('announcement-title');
    const subEl = document.getElementById('announcement-subtitle');
    if (!banner || !titleEl || !subEl) return;

    titleEl.textContent = title;
    subEl.textContent = subtitle;
    banner.classList.add('show');

    if (this.announcementTimeout) clearTimeout(this.announcementTimeout);

    this.announcementTimeout = setTimeout(() => {
      banner.classList.remove('show');
    }, duration);
  }

  showHandSummaryModal(gs) {
    const modal = document.getElementById('hand-summary-modal');
    const content = document.getElementById('hand-summary-content');
    if (!modal || !content) return;

    const cardsTeam0 = gs.collectedCardsCount[0] || 0;
    const cardsTeam1 = gs.collectedCardsCount[1] || 0;
    const ptsTeam0 = Math.max(0, cardsTeam0 - 20);
    const ptsTeam1 = Math.max(0, cardsTeam1 - 20);
    const s0 = gs.teamScoreBreakdown[0];
    const s1 = gs.teamScoreBreakdown[1];

    content.innerHTML = `
      <div class="summary-head">
        <h2>نهاية اليد رقم ${gs.handNumber}</h2>
        <p>${this.isOnlineMatch ? 'التفريقة الموالية غتبدا تلقائياً بعد 5 ثواني' : 'حساب الأوراق (المعدل 20 ورقة = 0 نقط)'}</p>
      </div>

      <div class="summary-grid">
        <div class="summary-card card-gold">
          <h3>فرقة 1 (الذهبي)</h3>
          <div class="summary-cards-num">${cardsTeam0} ورقة</div>
          <div class="summary-bonus">+${ptsTeam0} حجرة من الأوراق</div>
          <div class="summary-total">${s0.ouds} عواد · ${s0.hajrat} حجرات (${s0.total} نقطة)</div>
        </div>

        <div class="summary-card card-blue">
          <h3>فرقة 2 (الأزرق)</h3>
          <div class="summary-cards-num">${cardsTeam1} ورقة</div>
          <div class="summary-bonus">+${ptsTeam1} حجرة من الأوراق</div>
          <div class="summary-total">${s1.ouds} عواد · ${s1.hajrat} حجرات (${s1.total} نقطة)</div>
        </div>
      </div>
    `;

    const btnNext = document.getElementById('btn-next-hand');
    if (btnNext) {
      btnNext.style.display = (this.isHost || this.isOnlineMatch) ? 'inline-flex' : 'none';
    }

    this.openModal('hand-summary-modal');
  }

  showVictoryModal(gs) {
    const modal = document.getElementById('victory-modal');
    const content = document.getElementById('victory-modal-content');
    if (!modal || !content) return;

    if (this.audio) this.audio.playWin();

    const winnerTeam = gs.winnerTeam;
    const teamName = winnerTeam === 0 ? 'فرقة 1 (الذهبي)' : 'فرقة 2 (الأزرق)';
    const finalScores = gs.scores;
    const sWin = gs.teamScoreBreakdown[winnerTeam];

    let rewardHTML = '';
    if (this.lastMatchReward) {
      const r = this.lastMatchReward;
      const sign = r.delta >= 0 ? '+' : '';
      const cls = r.delta >= 0 ? 'gain' : 'loss';
      rewardHTML = `
        <div class="reward-banner">
          <div style="text-align:right;">
            <div style="font-size:12px;color:var(--text-soft);">الساحة: ${r.arena?.nameAr || ''}</div>
            <div style="font-size:14px;font-weight:800;">رصيدك الآن: ${r.trophies} 🏆</div>
          </div>
          <span class="reward-delta ${cls}">${sign}${r.delta} 🏆</span>
        </div>
        ${r.promoted ? `<div class="reward-promo">ترقية جديدة! وصلت إلى ${r.arena.nameAr}</div>` : ''}
      `;
    }

    content.innerHTML = `
      <div class="victory-overlay">
        <div class="victory-badge">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9"><path d="M6 9H4.5a2.5 2.5 0 0 1 0-5H6M18 9h1.5a2.5 2.5 0 0 0 0-5H18M4 22h16M10 14.66V17c0 .55-.47.98-.97 1.21C7.85 18.75 7 20.24 7 22M14 14.66V17c0 .55.47.98.97 1.21C16.15 18.75 17 20.24 17 22M18 2H6v7a6 6 0 0 0 12 0V2Z"/></svg>
        </div>
        <h1 class="victory-title">مبروك الفوز بالماتش!</h1>
        <h2 class="victory-winner">الفائز: ${teamName}</h2>
        <p class="victory-meta">ختمو الدفوع الثاني بـ <strong>${sWin.ouds} عواد و ${sWin.hajrat} حجرات (${finalScores[winnerTeam]} نقطة)</strong></p>
        <div class="victory-scoreline">
          فرقة 1 (${finalScores[0]}) — فرقة 2 (${finalScores[1]})
        </div>
        ${rewardHTML}
      </div>
    `;

    const btnRestart = document.getElementById('btn-restart-match');
    if (btnRestart) {
      btnRestart.style.display = (this.isHost || this.isOnlineMatch) ? 'inline-flex' : 'none';
      btnRestart.textContent = this.isOnlineMatch ? 'ماتش أونلاين جديد' : 'ماتش جديد';
    }

    this.openModal('victory-modal');
  }

  handleIncomingChat(msg) {
    const container = document.getElementById('chat-messages-box');
    if (!container) return;

    const div = document.createElement('div');
    div.className = 'chat-msg';
    const senderEl = document.createElement('div');
    senderEl.className = 'sender';
    senderEl.textContent = `${msg.senderName}:`;
    const textEl = document.createElement('div');
    textEl.className = 'text';
    textEl.textContent = msg.text;
    div.appendChild(senderEl);
    div.appendChild(textEl);
    container.appendChild(div);
    container.scrollTop = container.scrollHeight;
  }

  showToast(message) {
    const toast = document.getElementById('toast-notification');
    if (!toast) return;
    toast.textContent = message;
    toast.classList.add('show');
    if (this.toastTimeout) clearTimeout(this.toastTimeout);
    this.toastTimeout = setTimeout(() => {
      toast.classList.remove('show');
    }, 3400);
  }

  openModal(modalId) {
    const el = document.getElementById(modalId);
    if (el) el.classList.add('open');
  }

  closeModal(modalId) {
    const el = document.getElementById(modalId);
    if (el) el.classList.remove('open');
  }
}

window.addEventListener('DOMContentLoaded', () => {
  window.rondaClient = new RondaClient();
});
