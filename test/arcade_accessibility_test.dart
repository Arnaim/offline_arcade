import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/arcade_v2/minesweeper.dart';
import 'package:offline_games/games/arcade_v2/brick_breaker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  test('minesweeper accessible labels never reveal hidden mines', () {
    final g=MinesweeperEngine()..reset();
    expect(g.semanticTargets.length,64);
    expect(g.semanticTargets.every((t)=>t.label.endsWith('hidden')),isTrue);
    g.longPress(const Offset(3,3));
    expect(g.semanticTargets.first.label,contains('flagged'));
  });
  testWidgets('landscape brick breaker keeps board and controls accessible', (tester) async {
    await LocalStorage.init();
    tester.view.physicalSize=const Size(740,360);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home:ArcadeScreen(create:BrickBreakerEngine.new)));
    expect(find.text('Start').hitTestable(),findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds:60));
    expect(find.text('Launch').hitTestable(),findsOneWidget);
    expect(find.textContaining('DRAG TO STEER').hitTestable(),findsOneWidget);
    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.text('Resume').hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
