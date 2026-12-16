import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/card_model.dart';

/// Streamlined Moroccan Ronda Engine (4 simple core rules, 41 pts to win):
/// 1. Match a card on table (+ consecutive higher ranks in sequence).
/// 2. Ronda (2 same rank = +1) & Tringa (3 same rank = +5) at deal start.
/// 3. Darb (match card just placed = +1) & Missa (clear table = +1).
/// 4. Extra cards over 20 at end of hand = +1 each. First team to 41 wins!
class SimpleRondaEngine extends ChangeNotifier {
  static const int targetScore = 41;

  final Random _rng = Random();
  final String playerName;
  final String playerAvatar;

  List<RondaCard> deck = [];
  List<RondaCard> table = [];
  List<List<RondaCard>> hands = [[], [], [], []];
  List<int> scores = [0, 0];
  List<int> collectedCount = [0, 0];

  int handNumber = 0;
  int dealRound = 0; // 1 (4 cards), 2 (3 cards), 3 (3 cards)
  int dealerIndex = 0;
  int currentTurn = 0;
  int? lastCapturingSeat;

  RondaCard? lastDroppedCard; // for simple Darb (+1)
  RondaCard? lastPlayedCard;
  int? lastPlayedSeat;

  bool isHandOver = false;
  bool isMatchOver = false;
  int? winnerTeam;
  bool _disposed = false;
  Timer? _botTimer;
  Timer? _bannerTimer;

  GameBannerEvent? banner;

  late final List<({String name, String avatar, bool isBot})> _seats;

  SimpleRondaEngine({
    required this.playerName,
    required this.playerAvatar,
  }) {
    _seats = [
      (name: playerName, avatar: playerAvatar, isBot: false),
      (name: 'بوشعيب', avatar: 'djellaba', isBot: true),
      (name: 'ياسين (شريكك)', avatar: 'tea', isBot: true),
      (name: 'عزيز', avatar: 'fez', isBot: true),
    ];
    startMatch();
  }

  List<RondaPlayer> get players => List.generate(4, (i) {
        return RondaPlayer(
          seat: i,
          team: i % 2,
          name: _seats[i].name,
          avatar: _seats[i].avatar,
          isBot: _seats[i].isBot,
          cardCount: hands[i].length,
          hand: i == 0 ? hands[0] : const [],
        );
      });

  bool get isMyTurn => currentTurn == 0 && !isHandOver && !isMatchOver;

  void startMatch() {
    _botTimer?.cancel();
    scores = [0, 0];
    handNumber = 0;
    dealerIndex = 0;
    isMatchOver = false;
    winnerTeam = null;
    startNewHand();
  }

  void startNewHand() {
    _botTimer?.cancel();
    handNumber++;
    isHandOver = false;
    deck = RondaCard.createDeck()..shuffle(_rng);
    table = [];
    hands = [[], [], [], []];
    collectedCount = [0, 0];
    dealRound = 0;
    lastCapturingSeat = null;
    lastDroppedCard = null;
    lastPlayedCard = null;
    lastPlayedSeat = null;

    currentTurn = (dealerIndex + 1) % 4;
    _dealNextRound();
  }

  void _dealNextRound() {
    dealRound++;
    final count = dealRound == 1 ? 4 : 3;
    for (int i = 0; i < 4; i++) {
      final seat = (dealerIndex + 1 + i) % 4;
      hands[seat] = deck.sublist(0, count);
      deck.removeRange(0, count);
    }

    _checkSimpleRondaTringa();
    notifyListeners();

    if (!isMatchOver && currentTurn != 0) {
      _scheduleBotTurn(delayMs: 1100);
    }
  }

  /// Simple Ronda (+1) & Tringa (+5) check — clean & easy to follow
  void _checkSimpleRondaTringa() {
    final notices = <String>[];
    for (int seat = 0; seat < 4; seat++) {
      final counts = <int, int>{};
      for (final c in hands[seat]) {
        counts[c.rank] = (counts[c.rank] ?? 0) + 1;
      }
      final team = seat % 2;
      for (final entry in counts.entries) {
        if (entry.value >= 3) {
          scores[team] += 5;
          notices.add('${_seats[seat].name}: ترينغا (+5)');
        } else if (entry.value == 2) {
          scores[team] += 1;
          notices.add('${_seats[seat].name}: روندا (+1)');
        }
      }
    }
    if (notices.isNotEmpty) {
      _showBanner('إعلان الكارطة', notices.join(' · '));
    }
    _checkWin();
  }

  Set<String> getCapturableIds(RondaCard card) {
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

  void playMyCard(RondaCard card) {
    if (!isMyTurn) return;
    _playCard(0, card);
  }

  void _playCard(int seat, RondaCard card) {
    if (isHandOver || isMatchOver) return;
    final hand = hands[seat];
    final idx = hand.indexWhere((c) => c.id == card.id);
    if (idx == -1) return;

    final played = hand.removeAt(idx);
    final team = seat % 2;
    lastPlayedCard = played;
    lastPlayedSeat = seat;

    final capIds = getCapturableIds(played);
    if (capIds.isNotEmpty) {
      table.removeWhere((c) => capIds.contains(c.id));
      collectedCount[team] += 1 + capIds.length;
      lastCapturingSeat = seat;

      // Simple Darb (+1): matched the exact card just dropped by previous player
      if (lastDroppedCard != null && lastDroppedCard!.rank == played.rank) {
        scores[team] += 1;
        _showBanner('ضربة! (+1)', '${_seats[seat].name} ضرب الكارطة');
      }

      // Simple Missa (+1): cleared the whole table
      final isLastCardOfHand = deck.isEmpty && hands.every((h) => h.isEmpty);
      if (table.isEmpty && !isLastCardOfHand) {
        scores[team] += 1;
        _showBanner('ميسة! (+1)', '${_seats[seat].name} مسح الطابلة');
      }

      lastDroppedCard = null;
    } else {
      table.add(played);
      lastDroppedCard = played;
    }

    _checkWin();
    if (isMatchOver) {
      notifyListeners();
      return;
    }

    currentTurn = (currentTurn + 1) % 4;

    if (hands.every((h) => h.isEmpty)) {
      if (deck.isNotEmpty) {
        notifyListeners();
        _botTimer = Timer(const Duration(milliseconds: 950), () {
          if (!_disposed) _dealNextRound();
        });
      } else {
        _finishHand();
      }
      return;
    }

    notifyListeners();
    if (currentTurn != 0) {
      _scheduleBotTurn();
    }
  }

  void _scheduleBotTurn({int? delayMs}) {
    _botTimer?.cancel();
    final wait = delayMs ?? (750 + _rng.nextInt(450));
    _botTimer = Timer(Duration(milliseconds: wait), () {
      if (_disposed || isHandOver || isMatchOver || currentTurn == 0) return;
      final hand = hands[currentTurn];
      if (hand.isEmpty) return;

      // Smart lightweight bot heuristic
      RondaCard best = hand.first;
      int bestVal = -10;
      for (final c in hand) {
        int val = 0;
        final cap = getCapturableIds(c);
        if (lastDroppedCard != null && lastDroppedCard!.rank == c.rank) val += 100;
        if (cap.isNotEmpty) {
          val += cap.length * 25;
          if (cap.length == table.length) val += 40; // Missa!
        }
        if (val > bestVal) {
          bestVal = val;
          best = c;
        }
      }
      _playCard(currentTurn, best);
    });
  }

  void _finishHand() {
    // Remaining table cards go to last capturing team
    if (table.isNotEmpty && lastCapturingSeat != null) {
      collectedCount[lastCapturingSeat! % 2] += table.length;
      table.clear();
    }

    // Extra cards over 20 give +1 point each
    if (collectedCount[0] > 20) scores[0] += (collectedCount[0] - 20);
    if (collectedCount[1] > 20) scores[1] += (collectedCount[1] - 20);

    _checkWin();
    isHandOver = true;
    dealerIndex = (dealerIndex + 1) % 4;
    notifyListeners();
  }

  void _checkWin() {
    if (scores[0] >= targetScore) {
      isMatchOver = true;
      winnerTeam = 0;
    } else if (scores[1] >= targetScore) {
      isMatchOver = true;
      winnerTeam = 1;
    }
  }

  void _showBanner(String title, String subtitle) {
    banner = GameBannerEvent(title, subtitle);
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(milliseconds: 2400), () {
      if (_disposed) return;
      banner = null;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _botTimer?.cancel();
    _bannerTimer?.cancel();
    super.dispose();
  }
}
