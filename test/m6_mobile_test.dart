import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/racing/circuit_racing.dart';
import 'package:offline_games/games/racing/highway_dodge.dart';
import 'package:offline_games/games/racing/retro_3d_racing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  testWidgets(
    'circuit can hold steering and boost simultaneously on small screen',
    (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final sem = tester.ensureSemantics();
      try {
        final g = CircuitRacingEngine();
        await tester.pumpWidget(
          MaterialApp(home: ArcadeScreen(create: () => g)),
        );
        await tester.tap(find.text('Start'));
        await tester.pump();
        final left = find.bySemanticsLabel('Move left');
        expect(left.hitTestable(), findsOneWidget);
        expect(find.text('Boost').hitTestable(), findsOneWidget);
        expect(find.text('Brake').hitTestable(), findsOneWidget);
        final a = await tester.startGesture(tester.getCenter(left), pointer: 1);
        final b = await tester.startGesture(
          tester.getCenter(find.text('Boost')),
          pointer: 2,
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(g.held, containsAll(['Left', 'Boost']));
        await a.up();
        await b.up();
        await tester.pump();
        expect(g.held, isEmpty);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      } finally {
        sem.dispose();
      }
    },
  );
  testWidgets(
    'highway tap lane and retro turbo controls work on 320px screen',
    (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final highway = HighwayDodgeEngine();
      await tester.pumpWidget(
        MaterialApp(home: ArcadeScreen(create: () => highway)),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      final board = tester.getRect(find.byKey(const Key('arcade_playfield')));
      await tester.tapAt(
        board.topLeft + Offset(board.width * 0.75, board.height * 0.7),
      );
      await tester.pump();
      expect(highway.lane, 2);
      await tester.tap(find.byTooltip('Move left'));
      await tester.pump();
      expect(highway.lane, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      final retro = Retro3DRacingEngine();
      await tester.pumpWidget(
        MaterialApp(home: ArcadeScreen(create: () => retro)),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      final g = await tester.startGesture(tester.getCenter(find.text('Turbo')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(retro.held, contains('Turbo'));
      await g.up();
      await tester.pump();
      expect(retro.held, isEmpty);
      await tester.tap(find.text('Pause'));
      await tester.pump();
      final save = retro.save();
      await tester.pump(const Duration(milliseconds: 200));
      expect(retro.save(), save);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
