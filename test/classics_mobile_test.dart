import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/classics/sudoku.dart';
import 'package:offline_games/games/classics/nonogram.dart';
import 'package:offline_games/games/classics/solitaire.dart';
import 'package:offline_games/games/classics/connect_four.dart';
import 'package:offline_games/games/classics/reversi.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  testWidgets(
    'Sudoku selects a cell from the board and keypad on a small phone',
    (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final g = SudokuEngine(random: math.Random(1));
      await tester.pumpWidget(MaterialApp(home: ArcadeScreen(create: () => g)));
      await tester.tap(find.text('Start'));
      await tester.pump();
      final playfield = tester.getRect(
        find.byKey(const Key('arcade_playfield')),
      );
      final i = g.givens.indexOf(0);
      final point = g.cell(i).center;
      await tester.tapAt(
        playfield.topLeft +
            Offset(
              point.dx * playfield.width / 100,
              point.dy * playfield.height / 100,
            ),
      );
      await tester.pump();
      expect(g.selected, i);
      final number = find.widgetWithText(OutlinedButton, '${g.solution[i]}');
      expect(number.hitTestable(), findsOneWidget);
      await tester.tap(number);
      await tester.pump();
      expect(g.cells[i], g.solution[i]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
  testWidgets(
    'other classics accept legal taps and preserve offline mode controls',
    (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final n = NonogramEngine(random: math.Random(2)),
          s = SolitaireEngine(random: math.Random(2)),
          c = ConnectFourEngine(random: math.Random(2)),
          r = ReversiEngine(random: math.Random(2));
      for (final g in [n, s, c, r]) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(g.id),
            home: ArcadeScreen(create: () => g),
          ),
        );
        await tester.tap(find.text('Start'));
        await tester.pump();
        if (g is ConnectFourEngine || g is ReversiEngine) {
          await tester.tap(find.text('2 Players'));
          await tester.pump();
        }
        final field = tester.getRect(find.byKey(const Key('arcade_playfield')));
        final point = g is NonogramEngine
            ? g.rect(g.picture.indexOf(true)).center
            : g is SolitaireEngine
            ? const Offset(8, 8)
            : g is ReversiEngine
            ? const Offset(43.75, 31.25)
            : const Offset(50, 50);
        await tester.tapAt(
          field.topLeft +
              Offset(
                point.dx * field.width / 100,
                point.dy * field.height / 100,
              ),
        );
        await tester.pump();
        if (g is NonogramEngine) expect(g.cells.contains(1), isTrue);
        if (g is SolitaireEngine) expect(g.waste.length, 1);
        if (g is ConnectFourEngine) expect(g.moves, 1);
        if (g is ReversiEngine) expect(g.moves, 1);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      }
    },
  );
}
