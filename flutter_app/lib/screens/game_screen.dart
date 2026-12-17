import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/simple_ronda_engine.dart';
import '../models/card_model.dart';
import '../services/online_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chunky_widgets.dart';
import '../widgets/playing_card.dart';
import '../widgets/sheets.dart';
import '../widgets/tabletop_widgets.dart';

class GameScreen extends StatefulWidget {
  final ProfileService profileService;
  final OnlineService? onlineService;
  final bool isOnline;

  const GameScreen.solo({
    super.key,
    required this.profileService,
  })  : onlineService = null,
        isOnline = false;

  const GameScreen.online({
    super.key,
    required this.profileService,
    required OnlineService this.onlineService,
  }) : isOnline = true;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  SimpleRondaEngine? _solo;

  // Tactile hand selection & hover preview
  String? _selectedCardId;
  String? _hoveredCardId;
  bool _showEmotes = false;
  bool _recordedSoloWin = false;

  // Live round elapsed timer
  Timer? _roundClock;
  int _roundSeconds = 0;
  int _trackedHand = 1;
  int _trackedDealRound = 1;

  // Snappy play-to-center arc overlay state
  RondaCard? _flyingCard;
  Alignment _flyingFrom = Alignment.bottomCenter;
  int _flyingSeq = 0;
  String? _lastAnimatedSoloPlayKey;
  List<String> _prevOnlineTableIds = [];
  int _prevOnlineTurn = 0;

  // Floating seat emote bubble state
  int? _emoteSeat;
  String? _emoteText;
  int _lastSeenEmoteId = 0;
  Timer? _emoteTimer;

  @override
  void initState() {
    super.initState();
    if (!widget.isOnline) {
      _solo = SimpleRondaEngine(
        playerName: widget.profileService.profile.name,
        playerAvatar: widget.profileService.profile.avatar,
      );
      _solo!.addListener(_onSoloUpdate);
      _trackedHand = _solo!.handNumber;
      _trackedDealRound = _solo!.dealRound;
    } else {
      widget.onlineService!.addListener(_onOnlineUpdate);
      _trackedHand = widget.onlineService!.handNumber;
      _trackedDealRound = widget.onlineService!.dealRound;
      _prevOnlineTableIds = widget.onlineService!.tableCards.map((c) => c.id).toList();
      _prevOnlineTurn = widget.onlineService!.currentTurn;
    }

    _roundClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final isOver = widget.isOnline
          ? (widget.onlineService!.isHandOver || widget.onlineService!.isMatchOver)
          : (_solo!.isHandOver || _solo!.isMatchOver);
      if (!isOver) {
        setState(() => _roundSeconds++);
      }
    });
  }

  @override
  void dispose() {
    _roundClock?.cancel();
    _emoteTimer?.cancel();
    _solo?.removeListener(_onSoloUpdate);
    _solo?.dispose();
    widget.onlineService?.removeListener(_onOnlineUpdate);
    super.dispose();
  }

  void _syncRoundTimer(int handNum, int dealRound) {
    if (handNum != _trackedHand) {
      _trackedHand = handNum;
      _trackedDealRound = dealRound;
      _roundSeconds = 0;
      _selectedCardId = null;
    } else if (dealRound != _trackedDealRound) {
      _trackedDealRound = dealRound;
      _selectedCardId = null;
    }
  }

  Alignment _alignmentForRelativeSeat(int relSeat) {
    // 0 = Bottom (South), 1 = Right (East), 2 = Top (North), 3 = Left (West)
    switch (relSeat % 4) {
      case 1:
        return const Alignment(0.85, -0.02);
      case 2:
        return const Alignment(0.0, -0.72);
      case 3:
        return const Alignment(-0.85, -0.02);
      case 0:
      default:
        return const Alignment(0.0, 0.78);
    }
  }

  void _launchFlyingCard(RondaCard card, int relSeat) {
    _flyingCard = card;
    _flyingFrom = _alignmentForRelativeSeat(relSeat);
    _flyingSeq++;
  }

  void _onSoloUpdate() {
    if (!mounted) return;
    final solo = _solo!;
    _syncRoundTimer(solo.handNumber, solo.dealRound);

    if (solo.lastPlayedCard != null && solo.lastPlayedSeat != null) {
      final key =
          '${solo.handNumber}_${solo.dealRound}_${solo.lastPlayedSeat}_${solo.lastPlayedCard!.id}_${solo.deck.length}_${solo.table.length}';
      if (key != _lastAnimatedSoloPlayKey) {
        _lastAnimatedSoloPlayKey = key;
        _launchFlyingCard(solo.lastPlayedCard!, solo.lastPlayedSeat!);
      }
    }

    if (solo.isMatchOver && solo.winnerTeam == 0 && !_recordedSoloWin) {
      _recordedSoloWin = true;
      widget.profileService.recordSoloWin();
    }
    setState(() {});
  }

  void _onOnlineUpdate() {
    if (!mounted) return;
    final online = widget.onlineService!;
    _syncRoundTimer(online.handNumber, online.dealRound);

    final emote = online.lastEmote;
    if (emote != null && emote.id != _lastSeenEmoteId) {
      _lastSeenEmoteId = emote.id;
      _triggerSeatEmote(emote.seat, emote.text);
    }

    // Detect newly added card on table for play-to-center arc in online mode
    final newIds = online.tableCards.map((c) => c.id).toList();
    final added = online.tableCards.where((c) => !_prevOnlineTableIds.contains(c.id)).toList();
    if (added.isNotEmpty) {
      final relSeat = (_prevOnlineTurn - online.mySeat + 4) % 4;
      _launchFlyingCard(added.last, relSeat);
    }
    _prevOnlineTableIds = newIds;
    _prevOnlineTurn = online.currentTurn;

    setState(() {});
  }

  void _triggerSeatEmote(int seat, String text) {
    _emoteTimer?.cancel();
    setState(() {
      _emoteSeat = seat;
      _emoteText = text;
    });
    _emoteTimer = Timer(const Duration(milliseconds: 2200), () {
      if (!mounted) return;
      setState(() {
        _emoteSeat = null;
        _emoteText = null;
      });
    });
  }

  Set<String> _previewCaptureIds(RondaCard card, List<RondaCard> table) {
    final matching = table.where((c) => c.rank == card.rank).toList();
    if (matching.isEmpty) return {};
    final ids = matching.map((c) => c.id).toSet();
    int cur = card.rank;
    while (true) {
      final next = RondaCard.nextRank(cur);
      if (next == null) break;
      final nextCards = table.where((c) => c.rank == next).toList();
      if (nextCards.isEmpty) break;
      for (final c in nextCards) {
        ids.add(c.id);
      }
      cur = next;
    }
    return ids;
  }

  void _playCard(RondaCard card) {
    if (widget.profileService.soundEnabled) {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _selectedCardId = null;
      _hoveredCardId = null;
      _launchFlyingCard(card, 0);
    });
    if (widget.isOnline) {
      widget.onlineService!.playCard(card.id);
    } else {
      _solo!.playMyCard(card);
    }
  }

  void _handleCardTap(RondaCard card, bool isMyTurn) {
    if (!isMyTurn) return;
    if (_selectedCardId == card.id) {
      _playCard(card);
    } else {
      if (widget.profileService.soundEnabled) {
        HapticFeedback.selectionClick();
      }
      setState(() {
        _selectedCardId = card.id;
        _showEmotes = false;
      });
    }
  }

  void _sendQuickEmote(String text) {
    setState(() => _showEmotes = false);
    if (widget.profileService.soundEnabled) {
      HapticFeedback.lightImpact();
    }
    if (widget.isOnline) {
      widget.onlineService!.sendEmote(text);
    } else {
      _triggerSeatEmote(0, text);
    }
  }

  String _formatClock(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _confirmExit() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: ChunkySurface(
          padding: const EdgeInsets.all(22),
          radius: 26,
          color: AppColors.bgCream,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'مغادرة الطابلة؟',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.ink),
              ),
              const SizedBox(height: 6),
              const Text(
                'واش متأكد باغي ترجع للرئيسية؟',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: ChunkyButton(
                      label: 'لا، كمّل',
                      style: ChunkyButtonStyle.cream,
                      height: 46,
                      onPressed: () => Navigator.pop(ctx, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChunkyButton(
                      label: 'خروج',
                      style: ChunkyButtonStyle.danger,
                      height: 46,
                      onPressed: () => Navigator.pop(ctx, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (yes == true && mounted) {
      if (widget.isOnline) widget.onlineService!.leaveRoom();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final players = widget.isOnline ? widget.onlineService!.gamePlayers : _solo!.players;
    final tableCards = widget.isOnline ? widget.onlineService!.tableCards : _solo!.table;
    final scores = widget.isOnline ? widget.onlineService!.scores : _solo!.scores;
    final collected = widget.isOnline ? widget.onlineService!.collectedCount : _solo!.collectedCount;
    final deckCount = widget.isOnline ? widget.onlineService!.deckCount : _solo!.deck.length;
    final handNum = widget.isOnline ? widget.onlineService!.handNumber : _solo!.handNumber;
    final dealRound = widget.isOnline ? widget.onlineService!.dealRound : _solo!.dealRound;
    final currentTurn = widget.isOnline ? widget.onlineService!.currentTurn : _solo!.currentTurn;
    final isHandOver = widget.isOnline ? widget.onlineService!.isHandOver : _solo!.isHandOver;
    final isMatchOver = widget.isOnline ? widget.onlineService!.isMatchOver : _solo!.isMatchOver;
    final winnerTeam = widget.isOnline ? widget.onlineService!.winnerTeam : _solo!.winnerTeam;
    final banner = widget.isOnline ? widget.onlineService!.banner : _solo!.banner;
    final mySeat = widget.isOnline ? widget.onlineService!.mySeat : 0;
    final lastDroppedCard = widget.isOnline ? null : _solo!.lastDroppedCard;

    if (players.length < 4) {
      return const Scaffold(
        body: SkyBackdrop(
          child: Center(
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 4),
          ),
        ),
      );
    }

    // Seat order matching counter-clockwise Moroccan Ronda play (0 -> 1 -> 2 -> 3):
    // Bottom (South) -> Right (East) -> Top (North Partner) -> Left (West)
    final pSouth = players[mySeat % 4];
    final pRight = players[(mySeat + 1) % 4];
    final pTop = players[(mySeat + 2) % 4];
    final pLeft = players[(mySeat + 3) % 4];

    final isMyTurn = currentTurn == pSouth.seat && !isHandOver && !isMatchOver;
    final myTeam = pSouth.team;
    final oppTeam = 1 - myTeam;
    final activeRelativeSeat = (currentTurn - mySeat + 4) % 4;

    // Clear stale selection if card was already played or turn ended
    final effectiveSelectedId =
        isMyTurn && pSouth.hand.any((c) => c.id == _selectedCardId) ? _selectedCardId : null;
    final previewCardId = effectiveSelectedId ?? (isMyTurn ? _hoveredCardId : null);

    Set<String> captureHighlightIds = {};
    if (previewCardId != null && isMyTurn) {
      final found = pSouth.hand.where((c) => c.id == previewCardId);
      if (found.isNotEmpty) {
        captureHighlightIds = _previewCaptureIds(found.first, tableCards);
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        body: SkyBackdrop(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                final isCompactPhone = w < 385 || h < 690;

                // Responsive dimensions guaranteeing zero clipping on mobile screens
                final topHudH = isCompactPhone ? 46.0 : 52.0;
                final handCardW = (w < 365 ? 58.0 : (w > 540 ? 80.0 : w * 0.175)).clamp(58.0, 80.0);
                final handCardH = handCardW * 1.48;
                final bottomAreaH = handCardH + (isCompactPhone ? 68.0 : 80.0);

                final playfieldTop = topHudH;
                final playfieldH = math.max(280.0, h - playfieldTop - bottomAreaH);

                // Floating circular tabletop island geometry — balanced cleanly on both compact and tall phones
                final islandW = math.min(w - (isCompactPhone ? 18.0 : 24.0), 476.0);
                final topSeatBlockH = isCompactPhone ? 58.0 : 72.0;
                final maxIslandH = math.max(226.0, playfieldH - topSeatBlockH - 8.0);
                final islandH = math.min(maxIslandH, islandW * 0.96).clamp(226.0, 448.0);
                final islandLeft = (w - islandW) / 2;

                // Center the [Top Seat + Floating Island] composition vertically inside playfieldH
                final compositionH = topSeatBlockH + islandH;
                final compositionTop =
                    playfieldTop + math.max(2.0, (playfieldH - compositionH) * 0.48);
                final topSeatTop = compositionTop;
                final islandTop = compositionTop + topSeatBlockH - (isCompactPhone ? 12.0 : 10.0);
                final islandCenterY = islandTop + islandH * 0.48;

                final arrowRingSize = math.min(islandW, islandH) * 0.70;
                final opponentAvatarSize = isCompactPhone ? 40.0 : 46.0;
                final deckCardW = isCompactPhone ? 36.0 : 42.0;

                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    if (_selectedCardId != null || _showEmotes) {
                      setState(() {
                        _selectedCardId = null;
                        _showEmotes = false;
                      });
                    }
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. FLOATING CIRCULAR 3D TABLETOP ISLAND ARENA
                      Positioned(
                        left: islandLeft,
                        top: islandTop,
                        child: FloatingTabletopArena(
                          width: islandW,
                          height: islandH,
                        ),
                      ),

                      // 2. 3D CURVED DIRECTIONAL TURN ARROWS AROUND CENTER
                      Positioned(
                        left: (w - arrowRingSize) / 2,
                        top: islandCenterY - arrowRingSize / 2,
                        child: CurvedTurnArrows(
                          size: arrowRingSize,
                          isMyTurn: isMyTurn,
                          activeRelativeSeat: activeRelativeSeat,
                        ),
                      ),

                      // 3. THICK 3D DRAW DECK STACK + GOLDEN AMBER BEACON (UPPER-LEFT TABLE)
                      Positioned(
                        left: islandLeft + islandW * (isCompactPhone ? 0.11 : 0.12),
                        top: islandTop + islandH * 0.02,
                        child: DrawDeckStack(
                          deckCount: deckCount,
                          showBeacon: isMyTurn || (deckCount > 0 && pSouth.hand.isEmpty),
                          cardWidth: deckCardW,
                        ),
                      ),

                      // 4. CENTER PLAY ZONE (ORGANIC ROTATED TABLE CARDS)
                      Positioned(
                        left: (w - islandW * 0.56) / 2,
                        top: islandCenterY - (islandH * 0.56) / 2,
                        width: islandW * 0.56,
                        height: islandH * 0.56,
                        child: Center(
                          child: CenterPlayZone(
                            tableCards: tableCards,
                            captureHighlightIds: captureHighlightIds,
                            darbTargetCardId: isMyTurn ? lastDroppedCard?.id : null,
                            maxWidth: islandW * 0.56,
                            maxHeight: islandH * 0.56,
                          ),
                        ),
                      ),

                      // 5. TOP SEAT (NORTH PARTNER — HUGGING 12 O'CLOCK RIM)
                      Positioned(
                        top: topSeatTop,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: OpponentSeatCluster(
                            player: pTop,
                            isTurn: currentTurn == pTop.seat,
                            isAlly: pTop.team == myTeam,
                            position: OpponentPosition.top,
                            emoteText: _emoteSeat == pTop.seat ? _emoteText : null,
                            avatarSize: opponentAvatarSize,
                          ),
                        ),
                      ),

                      // 6. LEFT SEAT (WEST OPPONENT)
                      Positioned(
                        left: math.max(4.0, islandLeft - (isCompactPhone ? 6.0 : 12.0)),
                        top: islandCenterY - (isCompactPhone ? 46.0 : 52.0),
                        child: OpponentSeatCluster(
                          player: pLeft,
                          isTurn: currentTurn == pLeft.seat,
                          isAlly: pLeft.team == myTeam,
                          position: OpponentPosition.left,
                          emoteText: _emoteSeat == pLeft.seat ? _emoteText : null,
                          avatarSize: opponentAvatarSize,
                        ),
                      ),

                      // 7. RIGHT SEAT (EAST OPPONENT)
                      Positioned(
                        right: math.max(4.0, islandLeft - (isCompactPhone ? 6.0 : 12.0)),
                        top: islandCenterY - (isCompactPhone ? 46.0 : 52.0),
                        child: OpponentSeatCluster(
                          player: pRight,
                          isTurn: currentTurn == pRight.seat,
                          isAlly: pRight.team == myTeam,
                          position: OpponentPosition.right,
                          emoteText: _emoteSeat == pRight.seat ? _emoteText : null,
                          avatarSize: opponentAvatarSize,
                        ),
                      ),

                      // 8. SNAPPY PLAY-TO-CENTER FLYING CARD ARC
                      if (_flyingCard != null)
                        Positioned.fill(
                          child: FlyingCardArc(
                            key: ValueKey('fly_$_flyingSeq'),
                            card: _flyingCard!,
                            fromAlignment: _flyingFrom,
                            onDone: () {
                              if (mounted) setState(() => _flyingCard = null);
                            },
                          ),
                        ),

                      // 9. BOTTOM PLAYER SEAT BADGE & FANNED HAND
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 8,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_emoteSeat == pSouth.seat && _emoteText != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: TabletopEmoteBubble(text: _emoteText!),
                              ),

                            // South Seat Rounded-Square Avatar + Active Turn Cue Pill
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _SouthPlayerPill(
                                  player: pSouth,
                                  isTurn: isMyTurn,
                                  hasSelectedCard: effectiveSelectedId != null,
                                  selectedCaptureCount: captureHighlightIds.length,
                                  avatarSize: isCompactPhone ? 36 : 40,
                                ),
                              ],
                            ),
                            SizedBox(height: isCompactPhone ? 6 : 9),

                            // Player Fanned Hand with Bold Indicators & Tap Lift
                            SizedBox(
                              height: handCardH + 22,
                              child: _PlayerHandBar(
                                hand: pSouth.hand,
                                tableCards: tableCards,
                                lastDroppedCard: lastDroppedCard,
                                isMyTurn: isMyTurn,
                                selectedCardId: effectiveSelectedId,
                                hoveredCardId: _hoveredCardId,
                                cardWidth: handCardW,
                                cardHeight: handCardH,
                                previewCaptureIds: _previewCaptureIds,
                                onHoverChanged: (id) => setState(() => _hoveredCardId = id),
                                onCardTap: (card) => _handleCardTap(card, isMyTurn),
                                onCardFlickPlay: (card) {
                                  if (isMyTurn) _playCard(card);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 10. MINIMAL TOP HUD: TOP-LEFT TIMER / ROUND PILL & TOP-RIGHT COMPACT SCORE PILL
                      Positioned(
                        top: 8,
                        left: 12,
                        child: _TimerRoundPill(
                          clockText: _formatClock(_roundSeconds),
                          handNum: handNum,
                          dealRound: dealRound,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 12,
                        child: _CompactScorePill(
                          myScore: scores[myTeam],
                          oppScore: scores[oppTeam],
                        ),
                      ),

                      // 11. MINIMAL BOTTOM-LEFT SETTINGS GEAR BUTTON
                      Positioned(
                        bottom: 12,
                        left: 12,
                        child: ChunkyIconButton(
                          icon: Icons.settings_rounded,
                          tooltip: 'الإعدادات',
                          size: isCompactPhone ? 44 : 48,
                          onPressed: () => showGameSettingsSheet(
                            context,
                            profileService: widget.profileService,
                            myScore: scores[myTeam],
                            oppScore: scores[oppTeam],
                            myCollected: collected[myTeam],
                            oppCollected: collected[oppTeam],
                            onRules: () => showSimpleRulesSheet(context),
                            onLeave: _confirmExit,
                          ),
                        ),
                      ),

                      // 12. MINIMAL BOTTOM-RIGHT QUICK EMOTE BUTTON & POPUP TRAY
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (_showEmotes)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ChunkySurface(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                                  radius: 18,
                                  depth: 3.5,
                                  color: AppColors.bgCream,
                                  child: Wrap(
                                    spacing: 6,
                                    children: ['روندا!', 'واعر!', 'أتاي!', 'GG'].map((txt) {
                                      return GestureDetector(
                                        onTap: () => _sendQuickEmote(txt),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: AppColors.goldSoft,
                                            borderRadius: BorderRadius.circular(99),
                                            border: Border.all(color: AppColors.gold, width: 1.3),
                                          ),
                                          child: Text(
                                            txt,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 12,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ),
                            ChunkyIconButton(
                              icon: Icons.sentiment_satisfied_alt_rounded,
                              tooltip: 'رد فعل سريع',
                              size: isCompactPhone ? 44 : 48,
                              topColor: const Color(0xFFFFE47E),
                              bottomColor: AppColors.goldBright,
                              depthColor: AppColors.goldDepth,
                              iconColor: const Color(0xFF2E1C04),
                              onPressed: () => setState(() => _showEmotes = !_showEmotes),
                            ),
                          ],
                        ),
                      ),

                      // 13. FLOATING EVENT BANNER (RONDA / TRINGA / MISSA / DARB)
                      if (banner != null)
                        Positioned(
                          top: topHudH + 4,
                          left: 24,
                          right: 24,
                          child: IgnorePointer(
                            child: Center(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.78, end: 1.0),
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutBack,
                                builder: (context, scale, child) =>
                                    Transform.scale(scale: scale, child: child),
                                child: ChunkySurface(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                                  radius: 20,
                                  depth: 4,
                                  color: const Color(0xFF13334C),
                                  depthColor: const Color(0xFF0A1D2E),
                                  borderColor: AppColors.goldBright,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        banner.title,
                                        style: const TextStyle(
                                          color: AppColors.goldBright,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      Text(
                                        banner.subtitle,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                      // 14. HAND SUMMARY OVERLAY
                      if (isHandOver && !isMatchOver)
                        _RoundOverlay(
                          title: 'نهاية اليد #$handNum',
                          subtitle: 'كل ورقة فوق 20 = +1 نقطة',
                          myCards: collected[myTeam],
                          oppCards: collected[oppTeam],
                          myScore: scores[myTeam],
                          oppScore: scores[oppTeam],
                          buttonLabel: 'اليد الموالية',
                          onAction: () {
                            if (widget.isOnline) {
                              widget.onlineService!.nextHand();
                            } else {
                              _solo!.startNewHand();
                            }
                          },
                        ),

                      // 15. MATCH VICTORY OVERLAY
                      if (isMatchOver)
                        _VictoryOverlay(
                          didWin: winnerTeam == myTeam,
                          myScore: scores[myTeam],
                          oppScore: scores[oppTeam],
                          rewardDelta: widget.isOnline ? widget.onlineService!.rewardDelta : null,
                          onPlayAgain: () {
                            _recordedSoloWin = false;
                            if (widget.isOnline) {
                              widget.onlineService!.restartMatch();
                            } else {
                              _solo!.startMatch();
                            }
                          },
                          onHome: () {
                            if (widget.isOnline) widget.onlineService!.leaveRoom();
                            Navigator.pop(context);
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Top-left minimal pill HUD showing live round timer + hand/deal counter.
class _TimerRoundPill extends StatelessWidget {
  final String clockText;
  final int handNum;
  final int dealRound;

  const _TimerRoundPill({
    required this.clockText,
    required this.handNum,
    required this.dealRound,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, AppColors.bgCream],
          ),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: Colors.white, width: 1.8),
          boxShadow: [
            const BoxShadow(
              color: AppColors.borderDepth,
              offset: Offset(0, 3),
            ),
            BoxShadow(
              color: const Color(0xFF0B3D5E).withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppGradients.goldPill,
              ),
              child: const Icon(Icons.timer_rounded, size: 13.5, color: Color(0xFF2E1B03)),
            ),
            const SizedBox(width: 6),
            Text(
              clockText,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            Container(
              width: 1.2,
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 7),
              color: AppColors.borderDepth,
            ),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                'يد $handNum · $dealRound/3',
                style: const TextStyle(
                  color: AppColors.inkSoft,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Top-right ultra-compact score pill keeping the playfield clean and airy.
class _CompactScorePill extends StatelessWidget {
  final int myScore;
  final int oppScore;

  const _CompactScorePill({
    required this.myScore,
    required this.oppScore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, AppColors.bgCream],
        ),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white, width: 1.8),
        boxShadow: [
          const BoxShadow(
            color: AppColors.borderDepth,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: const Color(0xFF0B3D5E).withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ScoreMiniTag(label: 'فرقتك', score: myScore, color: AppColors.emerald),
          Container(
            width: 1.2,
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: AppColors.borderDepth,
          ),
          _ScoreMiniTag(label: 'الخصم', score: oppScore, color: AppColors.azure),
        ],
      ),
    );
  }
}

class _ScoreMiniTag extends StatelessWidget {
  final String label;
  final int score;
  final Color color;

  const _ScoreMiniTag({
    required this.label,
    required this.score,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: AppColors.inkSoft,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$score',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: color,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}

/// South player's rounded-square Moroccan avatar badge + live turn/selection prompt.
class _SouthPlayerPill extends StatelessWidget {
  final RondaPlayer player;
  final bool isTurn;
  final bool hasSelectedCard;
  final int selectedCaptureCount;
  final double avatarSize;

  const _SouthPlayerPill({
    required this.player,
    required this.isTurn,
    required this.hasSelectedCard,
    required this.selectedCaptureCount,
    required this.avatarSize,
  });

  @override
  Widget build(BuildContext context) {
    final promptText = hasSelectedCard
        ? (selectedCaptureCount > 0
            ? 'اضغط للأكل (+$selectedCaptureCount)!'
            : 'اضغط مرة ثانية للعب')
        : 'دورك — اختار ورقة';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MoroccanAvatarBadge(
          avatarKey: player.avatar,
          name: player.name,
          size: avatarSize,
          isTurn: isTurn,
          isAlly: true,
          showNameTag: false,
        ),
        const SizedBox(width: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: isTurn
                ? AppGradients.goldPill
                : LinearGradient(
                    colors: [
                      const Color(0xFF0E344D).withValues(alpha: 0.88),
                      const Color(0xFF144766).withValues(alpha: 0.88),
                    ],
                  ),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: isTurn ? Colors.white : Colors.white.withValues(alpha: 0.32),
              width: 1.6,
            ),
            boxShadow: isTurn
                ? AppShadows.turnGlow()
                : AppShadows.softLift(blur: 8, y: 3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                player.name,
                style: TextStyle(
                  color: isTurn ? const Color(0xFF2A1802) : Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (isTurn) ...[
                Container(
                  width: 4,
                  height: 4,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF5A3704),
                  ),
                ),
                Text(
                  promptText,
                  style: const TextStyle(
                    color: Color(0xFF2A1802),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Fanned tactile bottom hand with smooth tap-lift, capture/Darb/Missa tags,
/// and optional upward swipe-to-throw gesture.
class _PlayerHandBar extends StatelessWidget {
  final List<RondaCard> hand;
  final List<RondaCard> tableCards;
  final RondaCard? lastDroppedCard;
  final bool isMyTurn;
  final String? selectedCardId;
  final String? hoveredCardId;
  final double cardWidth;
  final double cardHeight;
  final Set<String> Function(RondaCard card, List<RondaCard> table) previewCaptureIds;
  final ValueChanged<String?> onHoverChanged;
  final ValueChanged<RondaCard> onCardTap;
  final ValueChanged<RondaCard> onCardFlickPlay;

  const _PlayerHandBar({
    required this.hand,
    required this.tableCards,
    required this.lastDroppedCard,
    required this.isMyTurn,
    required this.selectedCardId,
    required this.hoveredCardId,
    required this.cardWidth,
    required this.cardHeight,
    required this.previewCaptureIds,
    required this.onHoverChanged,
    required this.onCardTap,
    required this.onCardFlickPlay,
  });

  @override
  Widget build(BuildContext context) {
    if (hand.isEmpty) {
      return const Center(
        child: Text(
          'جاري التوزيع...',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    final total = hand.length;
    final mid = (total - 1) / 2.0;
    // Gentle overlap when 4 cards so double-digit ranks stay legible and corner buttons stay clear
    final overlap = total >= 4 ? (cardWidth < 62 ? -5.0 : -2.0) : 5.0;
    final step = cardWidth + overlap;
    final rowWidth = cardWidth + (total - 1) * step;

    // Paint non-selected cards first, then selected/hovered card on top for crisp 3D pop
    final paintOrder = List<int>.generate(total, (i) => i);
    final elevatedIndex = hand.indexWhere(
      (c) => (selectedCardId != null && c.id == selectedCardId) ||
          (selectedCardId == null && hoveredCardId != null && c.id == hoveredCardId),
    );
    if (elevatedIndex >= 0) {
      paintOrder.remove(elevatedIndex);
      paintOrder.add(elevatedIndex);
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: rowWidth + 24,
          height: cardHeight + 22,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: paintOrder.map((i) {
              final c = hand[i];
              final isSelected = selectedCardId == c.id;
              final isHovered = hoveredCardId == c.id;
              final angle = (isSelected || isHovered) ? 0.0 : (i - mid) * 0.055;
              final arcDrop = (i - mid).abs() * 4.5;
              final leftPos = 12 + i * step;

              // Compute helpful Moroccan Ronda tactical indicator during player's turn
              String? actionTag;
              Color? actionColor;
              if (isMyTurn) {
                final cap = previewCaptureIds(c, tableCards);
                if (cap.isNotEmpty) {
                  if (lastDroppedCard != null && lastDroppedCard!.rank == c.rank) {
                    actionTag = 'ضربة +1';
                    actionColor = AppColors.terracotta;
                  } else if (cap.length == tableCards.length && tableCards.isNotEmpty) {
                    actionTag = 'ميسة +1';
                    actionColor = AppColors.gold;
                  } else {
                    actionTag = 'أكل ${cap.length}';
                    actionColor = AppColors.emerald;
                  }
                }
              }

              return Positioned(
                key: ValueKey('hand_pos_${c.id}'),
                left: leftPos,
                bottom: 2,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: Duration(milliseconds: 220 + i * 45),
                  curve: Curves.easeOutBack,
                  builder: (context, dealT, child) => Transform.translate(
                    offset: Offset(0, arcDrop + (1 - dealT) * 28),
                    child: Opacity(
                      opacity: dealT.clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                  child: MouseRegion(
                    onEnter: (_) => onHoverChanged(c.id),
                    onExit: (_) => onHoverChanged(null),
                    child: GestureDetector(
                      onVerticalDragEnd: (details) {
                        if (isMyTurn && (details.primaryVelocity ?? 0) < -220) {
                          onCardFlickPlay(c);
                        }
                      },
                      child: AnimatedRotation(
                        duration: const Duration(milliseconds: 180),
                        turns: angle / (math.pi * 2),
                        child: PlayingCardWidget(
                          card: c,
                          width: cardWidth,
                          height: cardHeight,
                          isPlayable: isMyTurn,
                          isSelected: isSelected && isMyTurn,
                          isHighlighted: isHovered && isMyTurn && !isSelected,
                          actionTag: actionTag,
                          actionTagColor: actionColor,
                          onTap: () => onCardTap(c),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _RoundOverlay extends StatelessWidget {
  final String title;
  final String subtitle;
  final int myCards;
  final int oppCards;
  final int myScore;
  final int oppScore;
  final String buttonLabel;
  final VoidCallback onAction;

  const _RoundOverlay({
    required this.title,
    required this.subtitle,
    required this.myCards,
    required this.oppCards,
    required this.myScore,
    required this.oppScore,
    required this.buttonLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A2438).withValues(alpha: 0.62),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: ChunkySurface(
          padding: const EdgeInsets.all(22),
          radius: 26,
          depth: 6,
          color: AppColors.bgCream,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.ink),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SummaryTile(label: 'فرقتك', cards: myCards, total: myScore, color: AppColors.emerald),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SummaryTile(label: 'الخصم', cards: oppCards, total: oppScore, color: AppColors.azure),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ChunkyButton(
                label: buttonLabel,
                style: ChunkyButtonStyle.gold,
                onPressed: onAction,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final int cards;
  final int total;
  final Color color;

  const _SummaryTile({
    required this.label,
    required this.cards,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final bonus = math.max(0, cards - 20);
    return ChunkySurface(
      padding: const EdgeInsets.all(13),
      radius: 18,
      depth: 3,
      borderColor: color.withValues(alpha: 0.45),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w900, color: color, fontSize: 13.5)),
          const SizedBox(height: 5),
          Text('$cards ورقة', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink)),
          Text(
            '+$bonus نقط',
            style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w800),
          ),
          const Divider(height: 14),
          Text(
            'المجموع: $total / 41',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

class _VictoryOverlay extends StatelessWidget {
  final bool didWin;
  final int myScore;
  final int oppScore;
  final int? rewardDelta;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  const _VictoryOverlay({
    required this.didWin,
    required this.myScore,
    required this.oppScore,
    required this.rewardDelta,
    required this.onPlayAgain,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A2438).withValues(alpha: 0.68),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: ChunkySurface(
          padding: const EdgeInsets.all(24),
          radius: 28,
          depth: 6,
          color: AppColors.bgCream,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: didWin
                        ? AppGradients.goldPill
                        : const LinearGradient(colors: [AppColors.surfaceSoft, AppColors.border]),
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: didWin ? AppShadows.turnGlow() : null,
                  ),
                  child: Icon(
                    didWin ? Icons.emoji_events_rounded : Icons.replay_rounded,
                    size: 36,
                    color: didWin ? const Color(0xFF332004) : AppColors.inkSoft,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                didWin ? 'مبروك الربح!' : 'حظ أوفر المرة الجاية',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: AppColors.ink),
              ),
              const SizedBox(height: 6),
              Text(
                'فرقتك $myScore — الخصم $oppScore',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.inkSoft),
              ),
              if (rewardDelta != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.gold, width: 1.4),
                  ),
                  child: Text(
                    '${rewardDelta! >= 0 ? '+' : ''}$rewardDelta كأس',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: rewardDelta! >= 0 ? AppColors.success : AppColors.danger,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              ChunkyButton(
                label: 'ماتش جديد',
                style: ChunkyButtonStyle.gold,
                onPressed: onPlayAgain,
              ),
              const SizedBox(height: 10),
              ChunkyButton(
                label: 'الرئيسية',
                style: ChunkyButtonStyle.cream,
                onPressed: onHome,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
