import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/adventure/target_range.dart';
import 'package:offline_games/games/adventure/retro_maze_fps.dart';
import 'package:offline_games/games/adventure/alien_survival.dart';
import 'package:offline_games/games/adventure/dungeon_crawler.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  testWidgets(
    'maze forward and turn can be held together; pulse and pause reachable',
    (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final sem = tester.ensureSemantics();
      try {
        final g = RetroMazeFpsEngine();
        await tester.pumpWidget(
          MaterialApp(home: ArcadeScreen(create: () => g)),
        );
        await tester.tap(find.text('Start'));
        await tester.pump();
        final forward = find.text('Forward'),
            right = find.bySemanticsLabel('Move right');
        expect(forward.hitTestable(), findsOneWidget);
        expect(right.hitTestable(), findsOneWidget);
        final a = await tester.startGesture(
          tester.getCenter(forward),
          pointer: 1,
        );
        final b = await tester.startGesture(
          tester.getCenter(right),
          pointer: 2,
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(g.held, containsAll(['Forward', 'Right']));
        await a.up();
        await b.up();
        await tester.pump();
        expect(g.held, isEmpty);
        expect(find.text('Pulse').hitTestable(), findsOneWidget);
        await tester.tap(find.text('Pulse'));
        await tester.pump();
        expect(g.pulse, greaterThan(0));
        await tester.tap(find.text('Pause'));
        await tester.pump();
        final snap = g.save();
        await tester.pump(const Duration(milliseconds: 200));
        expect(g.save(), snap);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      } finally {
        sem.dispose();
      }
    },
  );
  testWidgets(
    'range tap, arena drag and dungeon directional touch on small screen',
    (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final range = TargetRangeEngine();
      await tester.pumpWidget(
        MaterialApp(home: ArcadeScreen(create: () => range)),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      range.tick(0.2);
      await tester.pump();
      final board = tester.getRect(find.byKey(const Key('arcade_playfield')));
      final p = range.targets.first.position;
      await tester.tapAt(
        board.topLeft +
            Offset(board.width * p.dx / 100, board.height * p.dy / 100),
      );
      await tester.pump();
      expect(range.hits, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      final arena = AlienSurvivalEngine();
      await tester.pumpWidget(
        MaterialApp(home: ArcadeScreen(create: () => arena)),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      final field = tester.getRect(find.byKey(const Key('arcade_playfield')));
      await tester.dragFrom(field.center, Offset(field.width * 0.3, 0));
      await tester.pump();
      expect(arena.target.dx, greaterThan(50));
      expect(find.text('Dash').hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      final dungeon = DungeonCrawlerEngine();
      await tester.pumpWidget(
        MaterialApp(home: ArcadeScreen(create: () => dungeon)),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      await tester.tap(find.byTooltip('Move right'));
      await tester.pump();
      expect(dungeon.player, 11);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
