import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/board_games/chess_game.dart';
import 'package:offline_games/games/board_games/ludo.dart';
import 'package:offline_games/games/card_games/color_clash.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  testWidgets(
    'Chess piece sprites, selection and legal move work on small phone',
    (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final g = ChessEngine(random: math.Random(1));
      await tester.pumpWidget(MaterialApp(home: ArcadeScreen(create: () => g)));
      await tester.tap(find.text('Start'));
      await tester.pump();
      await tester.tap(find.text('2 Players'));
      await tester.pump();
      final field = tester.getRect(find.byKey(const Key('arcade_playfield')));
      Offset square(String label) {
        final i = ChessEngine.index(label);
        return field.topLeft +
            Offset(
              (i % 8 + .5) * field.width / 8,
              (i ~/ 8 + .5) * field.height / 8,
            );
      }

      await tester.tapAt(square('e2'));
      await tester.pump();
      expect(g.selected, ChessEngine.index('e2'));
      await tester.tapAt(square('e4'));
      await tester.pump();
      expect(g.game.get('e4')!.type.name, 'p');
      expect(g.game.get('e2'), isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
  testWidgets('Ludo dice and Color Clash privacy handoff are reachable', (
    tester,
  ) async {
    await LocalStorage.init();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ludo = LudoEngine(random: math.Random(5));
    await tester.pumpWidget(
      MaterialApp(home: ArcadeScreen(create: () => ludo)),
    );
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Humans: 1'));
    await tester.pump();
    expect(ludo.humans, 2);
    await tester.tap(find.text('Roll dice'));
    await tester.pump();
    expect(ludo.rolls, greaterThan(0));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    final cards = ColorClashEngine(random: math.Random(5));
    await tester.pumpWidget(
      MaterialApp(home: ArcadeScreen(create: () => cards)),
    );
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Humans: 1'));
    await tester.pump();
    expect(cards.handoff, isTrue);
    expect(cards.visible, isEmpty);
    expect(find.text('Ready P1').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Ready P1'));
    await tester.pump();
    expect(cards.visible, hasLength(7));
    await tester.tap(find.text('Draw & pass'));
    await tester.pump();
    expect(cards.handoff, isTrue);
    expect(cards.visible, isEmpty);
    expect(find.text('Ready P2').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
