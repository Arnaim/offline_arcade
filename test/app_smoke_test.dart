import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/app/app.dart';
import 'package:offline_games/settings/settings_screen.dart';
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
    expect(find.textContaining('Daily challenge'), findsOneWidget);
    expect(find.textContaining('PLAYER 01'), findsOneWidget);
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

    // Rewards tab.
    await tester.tap(find.byIcon(Icons.emoji_events_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Rewards').hitTestable(), findsWidgets);

    // Settings is now opened from Home.
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Sound effects').hitTestable(), findsOneWidget);
    final settingsScroll = find.descendant(of:find.byType(SettingsScreen),matching:find.byType(Scrollable));
    await tester.scrollUntilVisible(find.text('Reset statistics'), 180, scrollable:settingsScroll);
    await tester.ensureVisible(find.text('Reset statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Reset statistics').hitTestable(), findsOneWidget);

    // Back to Home.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.text('Think. Tap. Repeat.').hitTestable(),
      findsOneWidget,
    );
  });
}