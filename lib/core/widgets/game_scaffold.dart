import 'package:flutter/material.dart';

import '../storage/local_storage.dart';
import '../models/player_progress.dart';
import '../../games/game_registry.dart';
import 'arcade_art.dart';
import 'game_registry_color.dart';

/// Shared frame for every game screen: back button, title, an optional
/// best-score chip and the game body.
///
/// Also tracks play time: the foreground time while this screen is open is
/// added to the statistics store when the screen is disposed.
class GameScaffold extends StatefulWidget {
  const GameScaffold({
    super.key,
    required this.title,
    required this.gameId,
    this.bestLabel,
    required this.child,
    this.paused = false,
    this.trackPaused = false,
    this.onPauseToggle,
    this.pauseMessage = 'Resume when you are ready.',
  });

  final String title;
  final String gameId;
  final String? bestLabel;
  final Widget child;
  final bool paused;
  final bool trackPaused;
  bool get timePaused => paused || trackPaused;
  final VoidCallback? onPauseToggle;
  final String pauseMessage;

  @override
  State<GameScaffold> createState() => _GameScaffoldState();
}

class _GameScaffoldState extends State<GameScaffold> with WidgetsBindingObserver {
  final Stopwatch _foregroundTime = Stopwatch();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) {
      _foregroundTime.start();
    }
  }

  @override
  void didUpdateWidget(covariant GameScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.timePaused != widget.timePaused) {
      if (widget.timePaused) {
        _foregroundTime.stop();
      } else if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _foregroundTime.start();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !widget.timePaused) {
      _foregroundTime.start();
    } else {
      _foregroundTime.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foregroundTime.stop();
    LocalStorage.instance.addPlayTime(_foregroundTime.elapsed, gameId: widget.gameId);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final game = gameById(widget.gameId);
    final skin = LocalStorage.instance.equippedSkin;
    final accent = skin != CabinetSkin.classic ? skin.color : (game == null ? scheme.primary : gameAccentFor(game, isDark: Theme.of(context).brightness == Brightness.dark));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 4),
                  if (game != null) ...[
                    if (MediaQuery.sizeOf(context).width >= 360) GameSprite(game: game, color: accent, size: 26),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Tooltip(message: widget.title, child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )),
                  ),
                  if (widget.onPauseToggle != null && !widget.paused) IconButton(
                    tooltip: 'Pause game', onPressed: widget.onPauseToggle, icon: const Icon(Icons.pause_circle_outline),
                  ),
                  if (widget.bestLabel != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width < 360 ? 82 : 112),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.bestLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(child: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(child: CustomPaint(painter: _CabinetBackdrop(
                  accent,
                  Theme.of(context).brightness == Brightness.dark,
                  widget.gameId,
                ))),
                ExcludeSemantics(excluding: widget.paused, child: AbsorbPointer(absorbing: widget.paused, child: widget.child)),
                if (widget.paused) ColoredBox(color: const Color(0xF010101C), child: Center(child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.pause_circle_outline, color: accent, size: 56),
                    const Text('PAUSED', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 28)),
                    const SizedBox(height: 8),
                    Text(widget.pauseMessage, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 20),
                    FilledButton.icon(onPressed: widget.onPauseToggle, icon: const Icon(Icons.play_arrow), label: const Text('Resume')),
                  ]),
                ))),
              ],
            )),
          ],
        ),
      ),
    );
  }
}
class _CabinetBackdrop extends CustomPainter {
  const _CabinetBackdrop(this.accent, this.dark, this.gameId);
  final Color accent;
  final bool dark;
  final String gameId;

  @override
  void paint(Canvas c, Size size) {
    final faint = Paint()..color = accent.withValues(alpha: dark ? 0.065 : 0.045);
    final line = Paint()..color = accent.withValues(alpha: dark ? 0.24 : 0.15)..strokeWidth = 2;
    final seed = gameId.codeUnits.fold<int>(0, (a,b) => a+b);
    for (var y = 12.0; y < size.height; y += 24) {
      for (var x = 12.0; x < size.width; x += 24) {
        if ((x ~/ 24 + y ~/ 24 + seed) % 3 == 0) {
          c.drawRect(Rect.fromLTWH(x,y,2,2), faint);
        }
      }
    }
    c.drawLine(const Offset(2,0), Offset(2,size.height), line);
    c.drawLine(Offset(size.width-2,0),Offset(size.width-2,size.height),line);
  }
  @override
  bool shouldRepaint(covariant _CabinetBackdrop oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.dark != dark || oldDelegate.gameId != gameId;
}
