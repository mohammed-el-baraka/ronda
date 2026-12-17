/**
 * Moroccan Ronda - Solo Offline Game Engine (v3.0)
 * Automatic declarations, 4-3-3 Tafri9a dealing, capture preview, and relaxed bot pacing.
 */

class SoloRondaGame {
  constructor(client, options = {}) {
    this.client = client;
    this.audio = window.rondaAudio;
    this.active = false;

    // Local Ronda Game State
    this.suits = ['oros', 'copas', 'espadas', 'bastos'];
    this.ranks = [1, 2, 3, 4, 5, 6, 7, 10, 11, 12];
    this.deck = [];
    this.table = [];
    this.hands = [[], [], [], []];
    this.scores = [0, 0];
    this.currentDfo3 = 1;
    this.handNumber = 0;
    this.dealerIndex = 0;
    this.currentTurn = 0;
    this.handDealRound = 0;
    this.tricksPlayedInHand = 0;
    this.lastPlayedInfo = null;
    this.darbStreak = 0;
    this.lastCapturingPlayer = null;
    this.collectedCards = [[], []];
    this.isMatchOver = false;

    const myName = options.playerName ? `${options.playerName} (أنت)` : 'الرايس (أنت)';
    const myAvatar = options.playerAvatar || 'tarboosh';

    this.botNames = [
      { name: myName, avatar: myAvatar },
      { name: 'بوشعيب الحريفي', avatar: 'djellaba' },
      { name: 'ياسين (الشريك)', avatar: 'tea' },
      { name: 'عزيز الروندا', avatar: 'fez' }
    ];
  }

  startSoloMatch() {
    this.active = true;
    if (this.client) this.client.isSoloMode = true;
    this.scores = [0, 0];
    this.currentDfo3 = 1;
    this.handNumber = 0;
    this.dealerIndex = 0;
    this.isMatchOver = false;
    this.startNewHand();
  }

  startNewHand() {
    this.handNumber++;
    this.deck = this.createShuffledDeck();
    this.table = [];
    this.collectedCards = [[], []];
    this.handDealRound = 0;
    this.tricksPlayedInHand = 0;
    this.lastPlayedInfo = null;
    this.darbStreak = 0;
    this.lastCapturingPlayer = null;
    this.hands = [[], [], [], []];

    this.currentTurn = (this.dealerIndex + 1) % 4;
    this.dealNextRound();
  }

  dealNextRound() {
    this.handDealRound++;
    const cardsPerPlayer = this.handDealRound === 1 ? 4 : 3;

    for (let i = 0; i < 4; i++) {
      const seat = (this.dealerIndex + 1 + i) % 4;
      this.hands[seat] = this.deck.splice(0, cardsPerPlayer);
    }

    const dealDuration = (cardsPerPlayer * 4 * 240) + 600;
    if (this.client && this.client.triggerTafri9aDealAnimation) {
      this.client.triggerTafri9aDealAnimation(this.handDealRound);
    }

    this.updateUI();

    const declarations = this.evaluateAutomaticDeclarations();

    let totalAnnouncementTime = 0;
    if (declarations.length > 0) {
      totalAnnouncementTime = declarations.length * 3800;
      setTimeout(() => {
        declarations.forEach((decl, idx) => {
          setTimeout(() => {
            if (!this.active) return;
            this.client.showAnnouncement(decl.title, decl.subtitle, 3500);
            if (this.audio) this.audio.playDeclaration(decl.type === 'tringa' || decl.type === 'quarteto' ? 'tringa' : 'ronda');
            this.updateUI();
          }, idx * 3800);
        });
      }, dealDuration);
    }

    const firstMoveWait = dealDuration + totalAnnouncementTime + 900;

    setTimeout(() => {
      if (!this.active || this.isMatchOver) return;
      if (this.currentTurn !== 0) {
        this.triggerBotTurn();
      }
    }, firstMoveWait);
  }

  evaluateAutomaticDeclarations() {
    const playerDeclarations = [];
    const teamDeclarations = [[], []];

    for (let p = 0; p < 4; p++) {
      const hand = this.hands[p] || [];
      const rankCounts = {};
      hand.forEach(c => rankCounts[c.rank] = (rankCounts[c.rank] || 0) + 1);

      const team = p % 2;
      const playerName = this.botNames[p]?.name || `لاعب ${p + 1}`;

      for (const [rankStr, count] of Object.entries(rankCounts)) {
        const rank = parseInt(rankStr, 10);

        if (count === 4) {
          const decl = {
            seat: p,
            team,
            type: 'quarteto',
            category: 3,
            rank,
            basePoints: 10,
            title: 'كواطرو (QUARTETO)!',
            subtitle: `${playerName} عنده كواطرو!`
          };
          playerDeclarations.push(decl);
          teamDeclarations[team].push(decl);
        } else if (count === 3) {
          const decl = {
            seat: p,
            team,
            type: 'tringa',
            category: 2,
            rank,
            basePoints: 5,
            title: 'ترينغا (TRINGA)!',
            subtitle: `${playerName} عنده ترينغا!`
          };
          playerDeclarations.push(decl);
          teamDeclarations[team].push(decl);
        } else if (count === 2) {
          const decl = {
            seat: p,
            team,
            type: 'ronda',
            category: 1,
            rank,
            basePoints: 1,
            title: 'روندا (RONDA)!',
            subtitle: `${playerName} عنده روندا!`
          };
          playerDeclarations.push(decl);
          teamDeclarations[team].push(decl);
        }
      }
    }

    const t0Decls = teamDeclarations[0];
    const t1Decls = teamDeclarations[1];

    const t0MaxCat = t0Decls.reduce((max, d) => Math.max(max, d.category), 0);
    const t1MaxCat = t1Decls.reduce((max, d) => Math.max(max, d.category), 0);

    let winningTeam = null;
    let isTie = false;
    let resultAnnouncement = null;

    if (t0MaxCat === 0 && t1MaxCat === 0) {
      return [];
    } else if (t0MaxCat > 0 && t1MaxCat === 0) {
      winningTeam = 0;
      const pts = t0Decls.reduce((sum, d) => sum + d.basePoints, 0);
      this.scores[0] += pts;
    } else if (t1MaxCat > 0 && t0MaxCat === 0) {
      winningTeam = 1;
      const pts = t1Decls.reduce((sum, d) => sum + d.basePoints, 0);
      this.scores[1] += pts;
    } else {
      if (t0MaxCat > t1MaxCat) {
        winningTeam = 0;
      } else if (t1MaxCat > t0MaxCat) {
        winningTeam = 1;
      } else {
        const cat = t0MaxCat;
        const t0Ranks = t0Decls.filter(d => d.category === cat).map(d => d.rank).sort((a, b) => b - a);
        const t1Ranks = t1Decls.filter(d => d.category === cat).map(d => d.rank).sort((a, b) => b - a);

        let compared = 0;
        const len = Math.max(t0Ranks.length, t1Ranks.length);
        for (let i = 0; i < len; i++) {
          const r0 = t0Ranks[i] || 0;
          const r1 = t1Ranks[i] || 0;
          if (r0 > r1) {
            compared = 1;
            break;
          } else if (r1 > r0) {
            compared = -1;
            break;
          }
        }

        if (compared > 0) winningTeam = 0;
        else if (compared < 0) winningTeam = 1;
        else isTie = true;
      }

      if (winningTeam !== null) {
        const totalPoints = [...t0Decls, ...t1Decls].reduce((sum, d) => sum + d.basePoints, 0);
        this.scores[winningTeam] += totalPoints;
        const winnerLabel = winningTeam === 0 ? 'فرقتكم' : 'فرقة الخصم';
        resultAnnouncement = {
          type: 'reward',
          title: 'ربح الكومبو!',
          subtitle: `${winnerLabel} خدات نقاط الكومبو كاملة (+${totalPoints} نقطة)`
        };
      } else if (isTie) {
        resultAnnouncement = {
          type: 'tie',
          title: 'تعادل (باطل)',
          subtitle: 'تساوات الكارطة عند الفرقتين بجوج (0 نقط)'
        };
      }
    }

    this.checkDfo3Win();

    const announcements = [...playerDeclarations];
    if (resultAnnouncement && (t0MaxCat > 0 && t1MaxCat > 0)) {
      announcements.push(resultAnnouncement);
    }
    return announcements;
  }

  createShuffledDeck() {
    const deck = [];
    for (const suit of this.suits) {
      for (const rank of this.ranks) {
        deck.push({
          id: `${suit}_${rank}`,
          suit,
          rank
        });
      }
    }
    for (let i = deck.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [deck[i], deck[j]] = [deck[j], deck[i]];
    }
    return deck;
  }

  getNextRank(rank) {
    const idx = this.ranks.indexOf(rank);
    if (idx >= 0 && idx < this.ranks.length - 1) return this.ranks[idx + 1];
    return null;
  }

  getCapturableCards(card) {
    const matching = this.table.filter(c => c.rank === card.rank);
    if (matching.length === 0) return [];

    const captured = [...matching];
    let cur = card.rank;
    while (true) {
      const next = this.getNextRank(cur);
      if (!next) break;
      const nextCards = this.table.filter(c => c.rank === next);
      if (nextCards.length > 0) {
        captured.push(...nextCards);
        cur = next;
      } else {
        break;
      }
    }
    return captured;
  }

  playCard(playerIndex, cardId) {
    if (this.isMatchOver) return;

    const hand = this.hands[playerIndex];
    const cardIndex = hand.findIndex(c => c.id === cardId);
    if (cardIndex === -1) return;

    const [playedCard] = hand.splice(cardIndex, 1);
    const team = playerIndex % 2;
    const capturable = this.getCapturableCards(playedCard);
    const isCapture = capturable.length > 0;
    const is9a3a = (this.tricksPlayedInHand + 1 === 40);

    if (this.client && this.client.triggerUnoPlayAnimation) {
      this.client.triggerUnoPlayAnimation(playerIndex, this.botNames[playerIndex].name, playedCard);
    }

    if (isCapture) {
      const capturedIds = new Set(capturable.map(c => c.id));
      this.table = this.table.filter(c => !capturedIds.has(c.id));
      this.collectedCards[team].push(playedCard, ...capturable);
      this.lastCapturingPlayer = playerIndex;

      if (navigator.vibrate) navigator.vibrate([40, 20, 60]);

      if (is9a3a && playedCard.rank === 12) {
        this.scores[team] += 5;
        this.client.showAnnouncement('القاعة بالشيخ!', `${this.botNames[playerIndex].name} ربح عود كامل (+5)`, 4000);
        if (this.audio) this.audio.playDeclaration('tringa');
      }

      if (this.lastPlayedInfo && !this.lastPlayedInfo.captured && this.lastPlayedInfo.card.rank === playedCard.rank) {
        this.darbStreak++;
        if (this.darbStreak === 1) {
          this.scores[team] += 1;
          this.client.showAnnouncement('ضربة!', `${this.botNames[playerIndex].name} جاب حجرة (+1)`, 3200);
          if (this.audio) this.audio.playDarb();
        } else if (this.darbStreak === 2) {
          this.scores[team] += 5;
          this.client.showAnnouncement('خلاص!', `${this.botNames[playerIndex].name} رد الصرف (+1 عود = 5 نقط)`, 3800);
          if (this.audio) this.audio.playKhlis();
        } else {
          this.scores[team] += 10;
          this.client.showAnnouncement('زيد خلص!', `${this.botNames[playerIndex].name} ربح 2 عواد (+10 نقط)`, 3800);
          if (this.audio) this.audio.playKhlis();
        }
      } else {
        this.darbStreak = 0;
      }

      if (this.table.length === 0 && !is9a3a) {
        this.scores[team] += 1;
        this.client.showAnnouncement('ميسة!', `${this.botNames[playerIndex].name} مسح الطابلة كاملة (+1)`, 3200);
        if (this.audio) this.audio.playMissa();
      } else {
        if (this.audio) this.audio.playCapture();
      }

      this.lastPlayedInfo = { playerIndex, card: playedCard, captured: true };
    } else {
      this.table.push(playedCard);
      this.darbStreak = 0;
      this.lastPlayedInfo = { playerIndex, card: playedCard, captured: false };
      if (this.audio) this.audio.playCardSnap();
    }

    this.tricksPlayedInHand++;
    this.checkDfo3Win();

    this.currentTurn = (this.currentTurn + 1) % 4;

    if (this.hands.every(h => h.length === 0)) {
      if (this.deck.length > 0) {
        setTimeout(() => this.dealNextRound(), 1100);
      } else {
        this.finishHand();
      }
    } else {
      this.updateUI();
      if (this.currentTurn !== 0 && !this.isMatchOver) {
        this.triggerBotTurn();
      }
    }
  }

  triggerBotTurn() {
    const delay = Math.floor(Math.random() * 700) + 1700;
    setTimeout(() => {
      if (!this.active || this.currentTurn === 0 || this.isMatchOver) return;
      const botHand = this.hands[this.currentTurn];
      if (!botHand || botHand.length === 0) return;

      let bestCard = botHand[0];
      let bestScore = -100;
      const is9a3a = (this.tricksPlayedInHand + 1 === 40);

      botHand.forEach(c => {
        let score = 0;
        const cap = this.getCapturableCards(c);
        if (is9a3a && c.rank === 12 && cap.length > 0) score += 500;
        if (this.lastPlayedInfo && !this.lastPlayedInfo.captured && c.rank === this.lastPlayedInfo.card.rank) score += 200;
        if (cap.length > 0) score += cap.length * 30;
        if (score > bestScore) {
          bestScore = score;
          bestCard = c;
        }
      });

      this.playCard(this.currentTurn, bestCard.id);
    }, delay);
  }

  finishHand() {
    if (this.table.length > 0 && this.lastCapturingPlayer !== null) {
      const sweepTeam = this.lastCapturingPlayer % 2;
      this.collectedCards[sweepTeam].push(...this.table);
      this.table = [];
    }

    const c0 = this.collectedCards[0].length;
    const c1 = this.collectedCards[1].length;
    const pts0 = Math.max(0, c0 - 20);
    const pts1 = Math.max(0, c1 - 20);
    if (c0 > 20) this.scores[0] += pts0;
    if (c1 > 20) this.scores[1] += pts1;

    this.checkDfo3Win();
    this.updateUI();

    if (this.isMatchOver) return;

    const s0 = { ouds: Math.floor(this.scores[0] / 5), hajrat: this.scores[0] % 5, total: this.scores[0] };
    const s1 = { ouds: Math.floor(this.scores[1] / 5), hajrat: this.scores[1] % 5, total: this.scores[1] };

    const modal = document.getElementById('hand-summary-modal');
    const content = document.getElementById('hand-summary-content');
    const btnNext = document.getElementById('btn-next-hand');
    if (btnNext) btnNext.style.display = 'inline-flex';

    if (modal && content) {
      content.innerHTML = `
        <div class="summary-head">
          <h2>نهاية اليد #${this.handNumber}</h2>
          <p>حساب الأوراق (المعدل 20 ورقة)</p>
        </div>
        <div class="summary-grid">
          <div class="summary-card card-gold">
            <h3>فرقتك (الذهبي)</h3>
            <div class="summary-cards-num">${c0} ورقة</div>
            <div class="summary-bonus">+${pts0} حجرة من الأوراق</div>
            <div class="summary-total">${s0.ouds} عواد · ${s0.hajrat} حجرات (${s0.total} نقطة)</div>
          </div>
          <div class="summary-card card-blue">
            <h3>فرقة البوتات (الأزرق)</h3>
            <div class="summary-cards-num">${c1} ورقة</div>
            <div class="summary-bonus">+${pts1} حجرة من الأوراق</div>
            <div class="summary-total">${s1.ouds} عواد · ${s1.hajrat} حجرات (${s1.total} نقطة)</div>
          </div>
        </div>
      `;
      modal.classList.add('open');
    }

    this.dealerIndex = (this.dealerIndex + 1) % 4;
  }

  checkDfo3Win() {
    if (this.currentDfo3 === 1) {
      for (let t = 0; t < 2; t++) {
        if (this.scores[t] >= 20) {
          this.currentDfo3 = 2;
          this.client.showAnnouncement('الدفوع الأول!', `${t === 0 ? 'فرقتك' : 'فرقة البوتات'} وصلو لـ 4 عواد (20 نقطة)`, 3800);
          break;
        }
      }
    }

    if (this.currentDfo3 === 2) {
      for (let t = 0; t < 2; t++) {
        if (this.scores[t] >= 41) {
          this.isMatchOver = true;
          if (this.audio) this.audio.playWin();
          const modal = document.getElementById('victory-modal');
          const content = document.getElementById('victory-modal-content');
          const btnRestart = document.getElementById('btn-restart-match');
          if (btnRestart) btnRestart.style.display = 'inline-flex';

          if (modal && content) {
            content.innerHTML = `
              <div class="victory-overlay">
                <div class="victory-badge">
                  <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9"><path d="M6 9H4.5a2.5 2.5 0 0 1 0-5H6M18 9h1.5a2.5 2.5 0 0 0 0-5H18M4 22h16M10 14.66V17c0 .55-.47.98-.97 1.21C7.85 18.75 7 20.24 7 22M14 14.66V17c0 .55.47.98.97 1.21C16.15 18.75 17 20.24 17 22M18 2H6v7a6 6 0 0 0 12 0V2Z"/></svg>
                </div>
                <h1 class="victory-title">مبروك الفوز بالماتش!</h1>
                <h2 class="victory-winner">الفائز: ${t === 0 ? 'فرقتك (الذهبي)' : 'فرقة البوتات (الأزرق)'}</h2>
                <div class="victory-scoreline">
                  فرقتك (${this.scores[0]}) — البوتات (${this.scores[1]})
                </div>
              </div>
            `;
            modal.classList.add('open');
          }
          break;
        }
      }
    }
  }

  updateUI() {
    const btnQuit = document.getElementById('btn-quit-game');
    if (btnQuit) btnQuit.style.display = 'inline-flex';

    const s0 = { ouds: Math.floor(this.scores[0] / 5), hajrat: this.scores[0] % 5, total: this.scores[0] };
    const s1 = { ouds: Math.floor(this.scores[1] / 5), hajrat: this.scores[1] % 5, total: this.scores[1] };

    this.client.renderTeamScoreTray('team0-score-tray', s0, 0);
    this.client.renderTeamScoreTray('team1-score-tray', s1, 1);

    const dfo3Text = this.currentDfo3 === 1 ? 'الدفوع 1 · الهدف 20' : 'الدفوع 2 · الهدف 41';
    const dfo3Badge = document.getElementById('dfo3-badge-display');
    if (dfo3Badge) dfo3Badge.textContent = dfo3Text;

    const cardsInDeal = this.handDealRound === 1 ? 4 : 3;
    const dealRoundEl = document.getElementById('deal-round-display');
    if (dealRoundEl) {
      dealRoundEl.textContent = `التفريقة ${this.handDealRound}/3 (${cardsInDeal} أوراق) · يد #${this.handNumber}`;
    }

    const p0 = { seat: 0, team: 0, name: this.botNames[0].name, avatar: this.botNames[0].avatar, cardsInHandCount: this.hands[0].length };
    const p1 = { seat: 1, team: 1, name: this.botNames[1].name, avatar: this.botNames[1].avatar, cardsInHandCount: this.hands[1].length };
    const p2 = { seat: 2, team: 0, name: this.botNames[2].name, avatar: this.botNames[2].avatar, cardsInHandCount: this.hands[2].length };
    const p3 = { seat: 3, team: 1, name: this.botNames[3].name, avatar: this.botNames[3].avatar, cardsInHandCount: this.hands[3].length };

    this.client.renderPlayerSeat('seat-south', p0, this.currentTurn === 0, this.dealerIndex === 0, true);
    this.client.renderPlayerSeat('seat-east', p1, this.currentTurn === 1, this.dealerIndex === 1, false);
    this.client.renderPlayerSeat('seat-north', p2, this.currentTurn === 2, this.dealerIndex === 2, false);
    this.client.renderPlayerSeat('seat-west', p3, this.currentTurn === 3, this.dealerIndex === 3, false);

    const isMyTurn = (this.currentTurn === 0 && !this.isMatchOver);
    this.client.setTurnHint(isMyTurn);

    if (this.client.updateCompactHud) {
      this.client.updateCompactHud({
        myScore: this.scores[0],
        oppScore: this.scores[1],
        handNumber: this.handNumber || 1,
        dealRound: this.handDealRound || 1,
        dfo3Text,
        deckCount: this.deck.length,
        isMyTurn
      });
    }

    const lastDroppedCard = (this.lastPlayedInfo && !this.lastPlayedInfo.captured)
      ? this.lastPlayedInfo.card
      : null;

    const handContainer = document.getElementById('my-hand-container');
    if (handContainer) {
      this.client.renderInteractiveHand(
        handContainer,
        this.hands[0],
        this.table,
        isMyTurn,
        lastDroppedCard ? lastDroppedCard.rank : null,
        (cardId) => this.playCard(0, cardId)
      );
    }

    const tableContainer = document.getElementById('table-cards-grid');
    if (tableContainer) {
      this.client.renderTableCards(
        tableContainer,
        this.table,
        isMyTurn && lastDroppedCard ? lastDroppedCard.id : null
      );
    }

    const deckEl = document.getElementById('table-deck-count');
    if (deckEl) {
      deckEl.textContent = `${this.deck.length}`;
    }
  }
}

window.SoloRondaGame = SoloRondaGame;
