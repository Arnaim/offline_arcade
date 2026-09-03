import 'package:flutter/material.dart';

/// Base state for every game screen.
///
/// Adds app-lifecycle observation so games can cancel timers and reset state
/// when the app goes to the background — a shared source of crash-proofing
/// across all games.
abstract class GameScreenState<T extends StatefulWidget> extends State<T>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      handleAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      handleAppResumed();
    }
  }

  /// Called when the app is backgrounded. Games cancel timers and reset to a
  /// safe state here.
  void handleAppPaused() {}

  /// Called when the app returns to the foreground.
  void handleAppResumed() {}
}