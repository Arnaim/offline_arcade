import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/sports/bowling.dart';
import 'package:offline_games/games/sports/mini_golf.dart';
import 'package:offline_games/games/sports/darts.dart';
import 'package:offline_games/games/sports/penalty_shootout.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  testWidgets('M5 touch aims, action buttons and pause on 320px screen', (
    tester,
  ) async {
    await LocalStorage.init();
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bowling = BowlingEngine();
    final golf = MiniGolfEngine();
    final darts = DartsEngine();
    final penalty = PenaltyShootoutEngine();
    for (final (engine, label) in [
      (bowling, 'Roll'),
      (golf, 'Putt'),
      (darts, 'Throw'),
      (penalty, 'Kick'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(home: ArcadeScreen(create: () => engine)),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      final field = tester.getRect(find.byKey(const Key('arcade_playfield')));
      await tester.tapAt(
        field.topLeft + Offset(field.width * 0.7, field.height * 0.2),
      );
      await tester.pump();
      expect(find.text(label).hitTestable(), findsOneWidget);
      await tester.tap(find.text(label));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Pause'));
      await tester.tap(find.text('Pause'));
      await tester.pump();
      final snapshot = engine.save();
      await tester.pump(const Duration(milliseconds: 200));
      expect(engine.save(), snapshot);
      expect(find.text('Resume'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
    expect(bowling.flight, greaterThan(0));
    expect(golf.strokes, 1);
    expect(darts.flight, greaterThan(0));
    expect(penalty.flight, greaterThan(0));
  });
}
