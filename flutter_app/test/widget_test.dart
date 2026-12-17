import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ronda_app/engine/simple_ronda_engine.dart';
import 'package:ronda_app/models/card_model.dart';
import 'package:ronda_app/screens/game_screen.dart';
import 'package:ronda_app/screens/home_screen.dart';
import 'package:ronda_app/services/online_service.dart';
import 'package:ronda_app/services/profile_service.dart';
import 'package:ronda_app/widgets/chunky_widgets.dart';
import 'package:ronda_app/widgets/playing_card.dart';
import 'package:ronda_app/widgets/tabletop_widgets.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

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

  testWidgets('HomeScreen renders cleanly on compact mobile viewport without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final profile = ProfileService();
    final online = OnlineService(profile);
    addTearDown(() {
      online.dispose();
      profile.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: HomeScreen(profileService: profile, onlineService: online),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('الروندا'), findsOneWidget);
    expect(find.text('ابدأ اللعب الآن'), findsOneWidget);
    expect(find.byType(MoroccanAvatarBadge), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GameScreen renders circular 3D tabletop, arrows, deck beacon, 4 seats & minimal HUD',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final profile = ProfileService();
    addTearDown(profile.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: GameScreen.solo(profileService: profile),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    // Verify all core visual tabletop components are mounted
    expect(find.byType(FloatingTabletopArena), findsOneWidget);
    expect(find.byType(CurvedTurnArrows), findsOneWidget);
    expect(find.byType(DrawDeckStack), findsOneWidget);
    expect(find.byType(OpponentSeatCluster), findsNWidgets(3));
    expect(find.byType(MoroccanAvatarBadge), findsNWidgets(4));

    // Verify minimal HUD elements (timer/round pill + settings gear button)
    expect(find.text('يد 1 · 1/3'), findsOneWidget);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
    expect(find.text('24'), findsOneWidget);

    // Open settings sheet via bottom-left gear button
    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('إعدادات الطابلة'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('GameScreen renders without overflow on compact 360x640 phone',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final profile = ProfileService();
    addTearDown(profile.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: GameScreen.solo(profileService: profile),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byType(FloatingTabletopArena), findsOneWidget);
    expect(find.byType(DrawDeckStack), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tapping a playable hand card selects/lifts it, tapping again plays it',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final profile = ProfileService();
    addTearDown(profile.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: GameScreen.solo(profileService: profile),
        ),
      ),
    );

    // Wait for bots (seats 1, 2, 3) to play so turn reaches player (seat 0)
    for (int i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    final playable = find.byWidgetPredicate(
      (w) => w is PlayingCardWidget && w.isPlayable && !w.faceDown,
    );
    expect(playable, findsNWidgets(4));

    // First tap lifts & selects the card without playing it yet
    await tester.tap(playable.first);
    await tester.pump(const Duration(milliseconds: 260));
    expect(
      find.byWidgetPredicate((w) => w is PlayingCardWidget && w.isSelected),
      findsOneWidget,
    );
    expect(playable, findsNWidgets(4));

    // Second tap on the selected card plays it to the center table
    await tester.tap(
      find.byWidgetPredicate((w) => w is PlayingCardWidget && w.isSelected),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.byWidgetPredicate((w) => w is PlayingCardWidget && w.isSelected),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
