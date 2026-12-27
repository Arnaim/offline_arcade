import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/quick_math/quick_math_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('original game pauses without losing remaining time', (tester) async {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
    await LocalStorage.init();
    await tester.pumpWidget(const MaterialApp(home:QuickMathScreen()));
    await tester.tap(find.byTooltip('Pause game'));
    await tester.pump();
    expect(find.text('PAUSED'),findsOneWidget);
    await tester.pump(const Duration(seconds:30));
    expect(find.text('PAUSED'),findsOneWidget);
    expect(find.text('Resume').hitTestable(),findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('PAUSED'),findsNothing);
    expect(LocalStorage.instance.totalSessions,0);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
