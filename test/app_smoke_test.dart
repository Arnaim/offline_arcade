import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/app/app.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });

  testWidgets('app boots to the home screen', (tester) async {
    await LocalStorage.init();
    await tester.pumpWidget(const OfflineGamesApp());
    await tester.pumpAndSettle();

    expect(
      find.text('OFFLINE ARCADE').hitTestable(),
      findsOneWidget,
    );
    expect(find.text('Think. Tap. Repeat.'), findsOneWidget);
    expect(find.text('Quick Play'), findsOneWidget);
    expect(find.textContaining('FEATURED'), findsOneWidget);
  });

  testWidgets('all four tabs render without exceptions', (tester) async {
    await LocalStorage.init();
    await tester.pumpWidget(const OfflineGamesApp());
    await tester.pumpAndSettle();

    // Games tab (filter chips are unique to it).
    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pumpAndSettle();
    expect(find.text('All').hitTestable(), findsOneWidget);
    expect(find.text('Quick Play').hitTestable(), findsNothing);

    // Stats tab.
    await tester.tap(find.byIcon(Icons.bar_chart_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Statistics').hitTestable(), findsOneWidget);
    expect(find.text('Total sessions'), findsOneWidget);

    // Settings tab.
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Sound & haptics').hitTestable(), findsOneWidget);
    expect(find.text('Reset statistics'), findsOneWidget);

    // Back to Home.
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    expect(
      find.text('Think. Tap. Repeat.').hitTestable(),
      findsOneWidget,
    );
  });
}