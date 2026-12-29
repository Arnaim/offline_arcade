import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/action/platformer.dart';
import 'package:offline_games/games/action/tower_defense.dart';
import 'package:offline_games/games/action/rhythm_tap.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  testWidgets('platformer direction remains held while another finger jumps', (
    tester,
  ) async {
    await LocalStorage.init();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sem = tester.ensureSemantics();
    try {
      final g = PlatformerEngine();
      await tester.pumpWidget(MaterialApp(home: ArcadeScreen(create: () => g)));
      await tester.tap(find.text('Start'));
      await tester.pump();
      final right = find.bySemanticsLabel('Move right');
      expect(right.hitTestable(), findsOneWidget);
      final drag = await tester.startGesture(
        tester.getCenter(right),
        pointer: 11,
      );
      await tester.pump();
      expect(g.held, 1);
      await tester.tap(find.text('Jump'), pointer: 12);
      await tester.pump();
      expect(g.grounded, isFalse);
      expect(g.held, 1);
      await drag.up();
      await tester.pump();
      expect(g.held, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    } finally {
      sem.dispose();
    }
  });
  testWidgets(
    'tower defense build and rhythm start are reachable on small phone',
    (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final g = TowerDefenseEngine();
      await tester.pumpWidget(MaterialApp(home: ArcadeScreen(create: () => g)));
      await tester.tap(find.text('Start'));
      await tester.pump();
      final field = tester.getRect(find.byKey(const Key('arcade_playfield')));
      final p = TowerDefenseEngine.center(16);
      await tester.tapAt(
        field.topLeft +
            Offset(p.dx * field.width / 100, p.dy * field.height / 100),
      );
      await tester.pump();
      expect(find.text('Bolt 55').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Bolt 55'));
      await tester.pump();
      expect(g.towers, hasLength(1));
      await tester.tap(find.text('Start wave'));
      await tester.pump();
      expect(g.wave, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      final rhythm = RhythmTapEngine();
      await tester.pumpWidget(
        MaterialApp(home: ArcadeScreen(create: () => rhythm)),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(rhythm.playing, isFalse);
      await tester.tap(find.text('Start rhythm'));
      await tester.pump();
      expect(rhythm.playing, isTrue);
      expect(find.text('1').hitTestable(), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
