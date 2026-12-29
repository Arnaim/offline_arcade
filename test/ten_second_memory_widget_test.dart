import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/core/widgets/hud.dart';
import 'package:offline_games/games/ten_second/ten_second_game.dart';
import 'package:offline_games/games/ten_second/ten_second_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryRounds extends TenSecondGame {
  @override
  ChallengeSpec generateChallenge() {
    final size = round == 1 ? 3 : 4;
    final pattern = size == 3 ? [0, 3, 7, 8] : [1, 5, 10, 14, 15];
    return current = ChallengeSpec(
      type: ChallengeType.memoryGrid,
      instruction: 'Remember the highlighted cells',
      gridSize: size,
      targetCount: pattern.length,
      pattern: pattern,
    );
  }
}

Finder cell(int i) => find.byKey(ValueKey('memory_cell_$i'));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  for (final size in [const Size(320, 640), const Size(640, 320)]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'memory grid fits and lights each round at $size $brightness',
        (tester) async {
          await LocalStorage.init();
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final game = _MemoryRounds();
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: TenSecondScreen(createGame: () => game),
            ),
          );
          for (var round = 1; round <= 2; round++) {
            await tester.pump(const Duration(milliseconds: 1400));
            final spec = game.current!;
            final count = spec.gridSize! * spec.gridSize!;
            expect(find.text('MEMORIZE THE LIT CELLS'), findsOneWidget);
            expect(
              find.byIcon(Icons.diamond),
              findsNWidgets(spec.targetCount!),
            );
            for (var i = 0; i < count; i++) {
              expect(cell(i).hitTestable(), findsOneWidget);
              final material = tester.widget<Material>(cell(i));
              final color = Theme.of(tester.element(cell(i))).colorScheme;
              expect(
                material.color,
                spec.pattern!.contains(i)
                    ? color.primary
                    : color.surfaceContainerHighest,
              );
            }
            await tester.tap(
              cell(spec.pattern!.first),
            ); // Preview taps do nothing.
            await tester.pump(const Duration(milliseconds: 1600));
            expect(
              find.byIcon(Icons.diamond),
              findsNWidgets(spec.targetCount!),
            );
            expect(
              tester
                  .widget<CountdownBar>(find.byType(CountdownBar))
                  .remainingMs,
              10000,
            );
            await tester.pump(const Duration(milliseconds: 200));
            expect(find.byIcon(Icons.diamond), findsNothing);
            expect(find.text('TAP THE CELLS YOU REMEMBER'), findsOneWidget);
            expect(
              tester
                  .widget<CountdownBar>(find.byType(CountdownBar))
                  .remainingMs,
              10000,
            );
            for (final index in spec.pattern!) {
              await tester.tap(cell(index));
              await tester.pump();
            }
            expect(game.round, round + 1);
            expect(game.lives, TenSecondGame.maxLives);
            await tester.pump(const Duration(milliseconds: 850));
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        },
      );
    }
  }
  testWidgets(
    'pause during preview restarts visible reveal; pause during input preserves time',
    (tester) async {
      await LocalStorage.init();
      final game = _MemoryRounds();
      await tester.pumpWidget(
        MaterialApp(home: TenSecondScreen(createGame: () => game)),
      );
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byTooltip('Pause game'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 15));
      expect(find.text('PAUSED'), findsOneWidget);
      await tester.tap(find.text('Resume'));
      await tester.pump();
      expect(find.byIcon(Icons.diamond), findsNWidgets(4));
      await tester.pump(const Duration(milliseconds: 1700));
      expect(find.byIcon(Icons.diamond), findsNWidgets(4));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(Icons.diamond), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      final before = tester
          .widget<CountdownBar>(find.byType(CountdownBar))
          .remainingMs;
      expect(before, 9000);
      await tester.tap(find.byTooltip('Pause game'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 15));
      await tester.tap(find.text('Resume'));
      await tester.pump();
      expect(find.byIcon(Icons.diamond), findsNothing);
      expect(
        tester.widget<CountdownBar>(find.byType(CountdownBar)).remainingMs,
        before,
      );
      expect(game.lives, TenSecondGame.maxLives);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
