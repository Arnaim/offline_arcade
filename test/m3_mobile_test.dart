import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/card_games/hearts.dart';
import 'package:offline_games/games/card_games/standard_deck.dart';
import 'package:offline_games/games/sports/pong.dart';
import 'package:offline_games/games/sports/air_hockey.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  testWidgets('Hearts card selection and pass controls fit a small phone', (
    tester,
  ) async {
    await LocalStorage.init();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final g = HeartsEngine(random: math.Random(1));
    await tester.pumpWidget(MaterialApp(home: ArcadeScreen(create: () => g)));
    await tester.tap(find.text('Start'));
    await tester.pump();
    final field = tester.getRect(find.byKey(const Key('arcade_playfield')));
    for (var i = 0; i < 3; i++) {
      final p = StandardDeck.handRect(i).center;
      await tester.tapAt(
        field.topLeft +
            Offset(p.dx * field.width / 100, p.dy * field.height / 100),
      );
      await tester.pump();
    }
    expect(g.passing, hasLength(3));
    expect(find.text('Pass 3 cards').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Pass 3 cards'));
    await tester.pump();
    expect(g.phase, isNot('pass'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
  testWidgets('Portrait Pong and Air Hockey respond to drag and pause', (
    tester,
  ) async {
    await LocalStorage.init();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pong = PongEngine(random: math.Random(2));
    await tester.pumpWidget(
      MaterialApp(home: ArcadeScreen(create: () => pong)),
    );
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Serve'));
    await tester.pump();
    expect(pong.serving, isFalse);
    final key = find.byKey(const Key('arcade_playfield'));
    await tester.drag(key, const Offset(70, 20));
    await tester.pump(const Duration(milliseconds: 35));
    expect(pong.playerX, greaterThan(55));
    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.text('Resume'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    final hockey = AirHockeyEngine(random: math.Random(2));
    await tester.pumpWidget(
      MaterialApp(home: ArcadeScreen(create: () => hockey)),
    );
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.drag(key, const Offset(45, 65));
    await tester.pump(const Duration(milliseconds: 35));
    expect(hockey.target.dx, greaterThan(55));
    expect(hockey.target.dy, greaterThanOrEqualTo(56));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
