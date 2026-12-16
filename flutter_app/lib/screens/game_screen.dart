import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../engine/simple_ronda_engine.dart';
import '../models/card_model.dart';
import '../services/online_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/playing_card.dart';
import '../widgets/sheets.dart';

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
  String? _hoveredCardId;
  bool _showEmotes = false;
  bool _recordedSoloWin = false;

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
    } else {
      widget.onlineService!.addListener(_onOnlineUpdate);
    }
  }

  @override
  void dispose() {
    _emoteTimer?.cancel();
    _solo?.removeListener(_onSoloUpdate);
    _solo?.dispose();
    widget.onlineService?.removeListener(_onOnlineUpdate);
    super.dispose();
  }

  void _onSoloUpdate() {
    if (!mounted) return;
    if (_solo!.isMatchOver && _solo!.winnerTeam == 0 && !_recordedSoloWin) {
      _recordedSoloWin = true;
      widget.profileService.recordSoloWin();
    }
    setState(() {});
  }

  void _onOnlineUpdate() {
    if (!mounted) return;
    final emote = widget.onlineService!.lastEmote;
    if (emote != null && emote.id != _lastSeenEmoteId) {
      _lastSeenEmoteId = emote.id;
      _triggerSeatEmote(emote.seat, emote.text);
    }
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

  void _sendQuickEmote(String text) {
    setState(() => _showEmotes = false);
    HapticFeedback.lightImpact();
    if (widget.isOnline) {
      widget.onlineService!.sendEmote(text);
    } else {
      _triggerSeatEmote(0, text);
    }
  }

  Future<void> _confirmExit() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('مغادرة الطابلة؟', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text('واش متأكد باغي ترجع للرئيسية؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لا')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(84, 42),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('خروج'),
          ),
        ],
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

    if (players.length < 4) {
      return const Scaffold(
        backgroundColor: AppColors.feltEdge,
        body: Center(child: CircularProgressIndicator(color: AppColors.goldBright)),
      );
    }

    final pSouth = players[mySeat % 4];
    final pEast = players[(mySeat + 1) % 4];
    final pNorth = players[(mySeat + 2) % 4];
    final pWest = players[(mySeat + 3) % 4];

    final isMyTurn = currentTurn == pSouth.seat && !isHandOver && !isMatchOver;
    final myTeam = pSouth.team;
    final oppTeam = 1 - myTeam;

    // Preview highlighted table cards for hovered card
    Set<String> captureHighlightIds = {};
    if (_hoveredCardId != null && isMyTurn) {
      final found = pSouth.hand.where((c) => c.id == _hoveredCardId);
      if (found.isNotEmpty) {
        captureHighlightIds = _previewCaptureIds(found.first, tableCards);
      }
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final cardW = screenWidth < 380 ? 64.0 : (screenWidth > 600 ? 84.0 : 72.0);
    final cardH = cardW * 1.54;
    final tableCardW = screenWidth < 380 ? 54.0 : 64.0;
    final tableCardH = tableCardW * 1.54;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: AppColors.feltEdge,
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 0.95,
              colors: [AppColors.feltCenter, AppColors.feltEdge],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    // 1. Minimal Score Top Bar
                    _ScoreHeader(
                      myScore: scores[myTeam],
                      oppScore: scores[oppTeam],
                      handNum: handNum,
                      dealRound: dealRound,
                      onExit: _confirmExit,
                      onRules: () => showSimpleRulesSheet(context),
                    ),

                    // 2. North Partner Seat
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: _OpponentSeat(
                        player: pNorth,
                        isTurn: currentTurn == pNorth.seat,
                        emoteText: _emoteSeat == pNorth.seat ? _emoteText : null,
                        horizontalCards: true,
                      ),
                    ),

                    // 3. Middle Row: West Opponent + Center Table + East Opponent
                    Expanded(
                      child: Row(
                        children: [
                          SizedBox(
                            width: screenWidth < 400 ? 74 : 92,
                            child: _OpponentSeat(
                              player: pWest,
                              isTurn: currentTurn == pWest.seat,
                              emoteText: _emoteSeat == pWest.seat ? _emoteText : null,
                              horizontalCards: false,
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Table Cards
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: tableCards.isEmpty
                                        ? Text(
                                            'الطابلة خاوية',
                                            style: TextStyle(
                                              color: Colors.white.withValues(alpha: 0.35),
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          )
                                        : Wrap(
                                            alignment: WrapAlignment.center,
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: tableCards.map((c) {
                                              return PlayingCardWidget(
                                                card: c,
                                                width: tableCardW,
                                                height: tableCardH,
                                                isHighlighted: captureHighlightIds.contains(c.id),
                                              );
                                            }).toList(),
                                          ),
                                  ),
                                  const SizedBox(height: 12),
                                  // Quiet Deck Counter Pill
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.28),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.12),
                                      ),
                                    ),
                                    child: Text(
                                      'باقي $deckCount ورقة',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white.withValues(alpha: 0.78),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(
                            width: screenWidth < 400 ? 74 : 92,
                            child: _OpponentSeat(
                              player: pEast,
                              isTurn: currentTurn == pEast.seat,
                              emoteText: _emoteSeat == pEast.seat ? _emoteText : null,
                              horizontalCards: false,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 4. South Player Area (Turn Hint + Nameplate + Fanned Hand)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      child: Column(
                        children: [
                          if (_emoteSeat == pSouth.seat && _emoteText != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: _EmoteBubble(text: _emoteText!),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _NameChip(
                                name: pSouth.name,
                                avatar: pSouth.avatar,
                                isTurn: isMyTurn,
                                accent: AppColors.goldBright,
                              ),
                              if (isMyTurn) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.goldBright,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: const Text(
                                    'دورك — اختار ورقة',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1A1408),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: cardH + 18,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(pSouth.hand.length, (i) {
                                final c = pSouth.hand[i];
                                final total = pSouth.hand.length;
                                final mid = (total - 1) / 2.0;
                                final angle = (i - mid) * 0.065;
                                final lift = ((i - mid).abs() * 4.0);
                                final isHovered = _hoveredCardId == c.id;

                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: MouseRegion(
                                    onEnter: (_) => setState(() => _hoveredCardId = c.id),
                                    onExit: (_) => setState(() => _hoveredCardId = null),
                                    child: Transform.translate(
                                      offset: Offset(0, lift),
                                      child: Transform.rotate(
                                        angle: isHovered ? 0 : angle,
                                        child: PlayingCardWidget(
                                          card: c,
                                          width: cardW,
                                          height: cardH,
                                          isPlayable: isMyTurn,
                                          isHighlighted: isHovered && isMyTurn,
                                          onTap: () {
                                            if (!isMyTurn) return;
                                            HapticFeedback.selectionClick();
                                            setState(() => _hoveredCardId = null);
                                            if (widget.isOnline) {
                                              widget.onlineService!.playCard(c.id);
                                            } else {
                                              _solo!.playMyCard(c);
                                            }
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Subtle Floating Event Banner (Ronda / Tringa / Missa / Darb)
                if (banner != null)
                  Positioned(
                    top: 74,
                    left: 24,
                    right: 24,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.84),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.goldBright.withValues(alpha: 0.65)),
                        ),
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
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Floating Quick Emote Button & Tray (Bottom-Left)
                Positioned(
                  bottom: 16,
                  left: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_showEmotes)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                          ),
                          child: Wrap(
                            spacing: 6,
                            children: ['روندا!', 'واعر!', 'أتاي!', 'GG'].map((txt) {
                              return ActionChip(
                                label: Text(txt, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                                backgroundColor: AppColors.goldSoft,
                                onPressed: () => _sendQuickEmote(txt),
                              );
                            }).toList(),
                          ),
                        ),
                      FloatingActionButton.small(
                        heroTag: 'emote_fab',
                        backgroundColor: Colors.black.withValues(alpha: 0.55),
                        foregroundColor: AppColors.goldBright,
                        elevation: 0,
                        onPressed: () => setState(() => _showEmotes = !_showEmotes),
                        child: const Icon(Icons.sentiment_satisfied_alt_rounded),
                      ),
                    ],
                  ),
                ),

                // Hand Summary Overlay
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

                // Match Victory Overlay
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
          ),
        ),
      ),
    );
  }
}

class _ScoreHeader extends StatelessWidget {
  final int myScore;
  final int oppScore;
  final int handNum;
  final int dealRound;
  final VoidCallback onExit;
  final VoidCallback onRules;

  const _ScoreHeader({
    required this.myScore,
    required this.oppScore,
    required this.handNum,
    required this.dealRound,
    required this.onExit,
    required this.onRules,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.feltHud.withValues(alpha: 0.9),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onExit,
            icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 22),
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: _TeamScoreChip(
              label: 'فرقتك',
              score: myScore,
              accent: AppColors.goldBright,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                const Text(
                  'الهدف 41',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.goldBright,
                  ),
                ),
                Text(
                  'يد $handNum · $dealRound/3',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _TeamScoreChip(
              label: 'الخصم',
              score: oppScore,
              accent: const Color(0xFF7DD3FC),
            ),
          ),
          IconButton(
            onPressed: onRules,
            icon: const Icon(Icons.help_outline_rounded, color: Colors.white70, size: 20),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _TeamScoreChip extends StatelessWidget {
  final String label;
  final int score;
  final Color accent;

  const _TeamScoreChip({
    required this.label,
    required this.score,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final pct = math.min(1.0, score / 41.0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
              Text(
                '$score',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 3.5,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _OpponentSeat extends StatelessWidget {
  final RondaPlayer player;
  final bool isTurn;
  final String? emoteText;
  final bool horizontalCards;

  const _OpponentSeat({
    required this.player,
    required this.isTurn,
    required this.emoteText,
    required this.horizontalCards,
  });

  @override
  Widget build(BuildContext context) {
    final accent = player.team == 0 ? AppColors.goldBright : const Color(0xFF7DD3FC);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (emoteText != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _EmoteBubble(text: emoteText!),
          ),
        _NameChip(
          name: player.name,
          avatar: player.avatar,
          isTurn: isTurn,
          accent: accent,
          compact: !horizontalCards,
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              player.cardCount,
              (i) => Transform.translate(
                offset: Offset((i - (player.cardCount - 1) / 2) * -6.0, 0),
                child: const PlayingCardWidget(
                  faceDown: true,
                  width: 22,
                  height: 34,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NameChip extends StatelessWidget {
  final String name;
  final String avatar;
  final bool isTurn;
  final Color accent;
  final bool compact;

  const _NameChip({
    required this.name,
    required this.avatar,
    required this.isTurn,
    required this.accent,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: isTurn ? AppColors.goldBright : accent.withValues(alpha: 0.35),
          width: isTurn ? 2 : 1,
        ),
        boxShadow: isTurn
            ? [BoxShadow(color: AppColors.goldBright.withValues(alpha: 0.4), blurRadius: 12)]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AvatarOption.iconFor(avatar), size: compact ? 13 : 15, color: accent),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: compact ? 46 : 95),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 10.5 : 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmoteBubble extends StatelessWidget {
  final String text;
  const _EmoteBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.gold, width: 1.5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 12,
          fontWeight: FontWeight.w800,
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
      color: Colors.black.withValues(alpha: 0.65),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _SummaryTile(label: 'فرقتك', cards: myCards, total: myScore, color: AppColors.emerald),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryTile(label: 'الخصم', cards: oppCards, total: oppScore, color: AppColors.gold),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ElevatedButton(onPressed: onAction, child: Text(buttonLabel)),
          ],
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgCream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 6),
          Text('$cards ورقة', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          Text('+$bonus نقط', style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w700)),
          const Divider(height: 16),
          Text('المجموع: $total / 41', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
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
      color: Colors.black.withValues(alpha: 0.7),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              didWin ? Icons.emoji_events_rounded : Icons.replay_rounded,
              size: 54,
              color: didWin ? AppColors.gold : AppColors.inkMuted,
            ),
            const SizedBox(height: 10),
            Text(
              didWin ? 'مبروك الربح!' : 'حظ أوفر المرة الجاية',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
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
                  borderRadius: BorderRadius.circular(12),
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
            ElevatedButton(onPressed: onPlayAgain, child: const Text('ماتش جديد')),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: onHome, child: const Text('الرئيسية')),
          ],
        ),
      ),
    );
  }
}
