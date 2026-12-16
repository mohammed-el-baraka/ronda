import 'package:flutter_test/flutter_test.dart';
import 'package:ronda_app/engine/simple_ronda_engine.dart';
import 'package:ronda_app/models/card_model.dart';

void main() {
  test('Deck has 40 authentic Moroccan cards (4 suits x 10 ranks)', () {
    final deck = RondaCard.createDeck();
    expect(deck.length, 40);
    expect(RondaCard.nextRank(7), 10);
    expect(RondaCard.nextRank(12), isNull);
  });

  test('SimpleRondaEngine deals 4 cards per player on round 1', () {
    final engine = SimpleRondaEngine(playerName: 'الرايس', playerAvatar: 'tarboosh');
    expect(engine.dealRound, 1);
    for (int i = 0; i < 4; i++) {
      expect(engine.hands[i].length, 4);
    }
    expect(engine.deck.length, 24);
    engine.dispose();
  });

  test('Sequence capture takes matching rank plus consecutive higher ranks', () {
    final engine = SimpleRondaEngine(playerName: 'الرايس', playerAvatar: 'tarboosh');
    engine.table = const [
      RondaCard(id: 'oros_5', suit: 'oros', rank: 5),
      RondaCard(id: 'copas_6', suit: 'copas', rank: 6),
      RondaCard(id: 'espadas_7', suit: 'espadas', rank: 7),
      RondaCard(id: 'bastos_11', suit: 'bastos', rank: 11),
    ];
    final cap = engine.getCapturableIds(const RondaCard(id: 'bastos_5', suit: 'bastos', rank: 5));
    expect(cap, containsAll(['oros_5', 'copas_6', 'espadas_7']));
    expect(cap, isNot(contains('bastos_11')));
    engine.dispose();
  });
}
