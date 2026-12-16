import 'package:flutter/material.dart';

class RondaCard {
  final String id;
  final String suit; // oros, copas, espadas, bastos
  final int rank; // 1..7, 10, 11, 12

  const RondaCard({
    required this.id,
    required this.suit,
    required this.rank,
  });

  String get assetPath => 'assets/cards/${suit}_$rank.png';

  factory RondaCard.fromJson(Map<String, dynamic> json) {
    final suit = json['suit']?.toString() ?? 'oros';
    final rank = (json['rank'] is int)
        ? json['rank'] as int
        : int.tryParse(json['rank']?.toString() ?? '1') ?? 1;
    final id = json['id']?.toString() ?? '${suit}_$rank';
    return RondaCard(id: id, suit: suit, rank: rank);
  }

  static const List<String> suits = ['oros', 'copas', 'espadas', 'bastos'];
  static const List<int> ranks = [1, 2, 3, 4, 5, 6, 7, 10, 11, 12];

  static int? nextRank(int rank) {
    final idx = ranks.indexOf(rank);
    if (idx < 0 || idx >= ranks.length - 1) return null;
    return ranks[idx + 1];
  }

  static List<RondaCard> createDeck() {
    final cards = <RondaCard>[];
    for (final s in suits) {
      for (final r in ranks) {
        cards.add(RondaCard(id: '${s}_$r', suit: s, rank: r));
      }
    }
    return cards;
  }
}

class AvatarOption {
  final String key;
  final String label;
  final IconData icon;

  const AvatarOption(this.key, this.label, this.icon);

  static const List<AvatarOption> all = [
    AvatarOption('tarboosh', 'الرايس', Icons.workspace_premium_rounded),
    AvatarOption('fez', 'النجمة', Icons.star_rounded),
    AvatarOption('djellaba', 'الدرع', Icons.shield_rounded),
    AvatarOption('tea', 'أتاي', Icons.local_cafe_rounded),
    AvatarOption('sheikh', 'الشيخ', Icons.auto_awesome_rounded),
    AvatarOption('mustache', 'الهلال', Icons.nights_stay_rounded),
  ];

  static IconData iconFor(String key) {
    for (final a in all) {
      if (a.key == key) return a.icon;
    }
    return all.first.icon;
  }
}

class RondaPlayer {
  final int seat;
  final int team; // 0 = Your team (South/North), 1 = Opponents (East/West)
  final String name;
  final String avatar;
  final bool isBot;
  final int trophies;
  final int cardCount;
  final List<RondaCard> hand;

  const RondaPlayer({
    required this.seat,
    required this.team,
    required this.name,
    required this.avatar,
    this.isBot = false,
    this.trophies = 0,
    this.cardCount = 0,
    this.hand = const [],
  });
}

class GameBannerEvent {
  final String title;
  final String subtitle;
  const GameBannerEvent(this.title, this.subtitle);
}

class PlayerProfile {
  String playerId;
  String name;
  String avatar;
  int trophies;
  int wins;

  PlayerProfile({
    required this.playerId,
    required this.name,
    required this.avatar,
    this.trophies = 0,
    this.wins = 0,
  });

  String get rankTitle {
    if (trophies >= 600) return 'الرايس';
    if (trophies >= 300) return 'معلم';
    if (trophies >= 100) return 'حريفي';
    return 'مبتدئ';
  }
}
