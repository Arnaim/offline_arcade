import 'package:flutter/material.dart';

import '../core/services/settings_controller.dart';
import '../home/app_shell.dart';
import '../core/widgets/achievement_overlay.dart';
import 'theme/app_theme.dart';

/// Root widget: wires the Material 3 theme (system/light/dark) to the
/// persisted theme mode.
class OfflineGamesApp extends StatelessWidget {
  const OfflineGamesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SettingsController.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Offline Arcade',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: SettingsController.instance.themeMode,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(data: media.copyWith(disableAnimations: media.disableAnimations || SettingsController.instance.reducedMotion), child: AchievementOverlay(child: child ?? const SizedBox.shrink()));
          },
          home: const AppShell(),
        );
      },
    );
  }
}