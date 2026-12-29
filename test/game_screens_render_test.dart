import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/game_registry.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });

  for (final game in gameRegistry) {
    for (final size in [const Size(360,780),const Size(320,640)]) {
    testWidgets('${game.title} renders at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // The game builder functions ignore their context, so `Builder` can
      // hand them a real one.
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: Builder(builder: game.builder),
        ),
      );
      // Let startup timers / animations run for a moment.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
      final start = find.text('Start').hitTestable();
      if (start.evaluate().length == 1) {
        await tester.tap(start);
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 1500));
      expect(tester.takeException(), isNull);

      // Tear the screen down so its timers are cancelled before the test ends.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
    }
  }
}