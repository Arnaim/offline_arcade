import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import 'reaction_game.dart';

/// Game 1 — Reaction: tap the moment the screen turns green.
class ReactionScreen extends StatefulWidget {
  const ReactionScreen({super.key});

  static const gameId = 'reaction';

  @override
  State<ReactionScreen> createState() => _ReactionScreenState();
}

class _ReactionScreenState extends GameScreenState<ReactionScreen> {
  final ReactionGame _game = ReactionGame();
  Timer? _tick;
  Timer? _oneShot;
  int? _bestMs;
  bool _newBest = false;
  bool _saved = false;

  final Stopwatch _clock = Stopwatch()..start();
  int get _nowMs => _clock.elapsedMilliseconds;

  @override
  void initState() {
    super.initState();
    _bestMs = LocalStorage.instance.getBestScore(ReactionScreen.gameId);
  }

  @override
  void dispose() {
    _tick?.cancel();
    _oneShot?.cancel();
    super.dispose();
  }

  @override
  void handleAppPaused() {
    _tick?.cancel();
    _oneShot?.cancel();
    if (!_game.isComplete && _game.phase != ReactionPhase.ready) {
      setState(_game.reset);
    }
  }

  void _start() {
    if (_game.phase == ReactionPhase.waiting || _game.phase == ReactionPhase.go || _game.isComplete) return;
    SoundService.tap();
    setState(() => _game.beginWait(_game.nextWaitMs(), _nowMs));
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 8), (_) {
      _game.tick(_nowMs);
      if (_game.phase == ReactionPhase.go) {
        _tick?.cancel();
        setState(() {});
      }
    });
  }

  void _onTap() {
    final result = _game.tap(_nowMs);
    switch (result) {
      case ReactionTapResult.ignored:
        return;
      case ReactionTapResult.tooEarly:
        SoundService.wrong();
        _tick?.cancel();
        setState(() {});
        _schedule(Duration(milliseconds: 900), _start);
      case ReactionTapResult.recorded:
        SoundService.correct();
        _tick?.cancel();
        if (_game.isComplete) {
          _finish();
        } else {
          setState(() {});
          _schedule(Duration(milliseconds: 650), _start);
        }
    }
  }

  void _schedule(Duration d, VoidCallback action) {
    _oneShot?.cancel();
    _oneShot = Timer(d, () {
      if (mounted) action();
    });
  }

  Future<void> _finish() async {
    setState(() {});
    if (!_saved) {
      _saved = true;
      final isNewBest = await LocalStorage.instance.updateBestScore(
        ReactionScreen.gameId,
        _game.bestMs,
        lowerIsBetter: true,
      );
      await LocalStorage.instance.recordSession(ReactionScreen.gameId);
      _bestMs = LocalStorage.instance.getBestScore(ReactionScreen.gameId);
      _newBest = isNewBest;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final bestLabel =
        _bestMs != null ? 'Best $_bestMs ms' : null;
    return GameScaffold(
      title: 'Reaction',
      gameId: ReactionScreen.gameId,
      bestLabel: bestLabel,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: HudBar(
              children: [
                HudChip(label: 'Attempts', value: '${_game.attempts}/5'),
                HudChip(label: 'False starts', value: '${_game.falseStarts}'),
                if (_game.averageMs > 0)
                  HudChip(
                    label: 'Avg',
                    value: '${_game.averageMs.round()} ms',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildStage(context)),
        ],
      ),
    );
  }

  Widget _buildStage(BuildContext context) {
    switch (_game.phase) {
      case ReactionPhase.ready:
        return _Stage(
          color: Theme.of(context).colorScheme.surfaceContainer,
          onTap: _start,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'How fast can you react?',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap the moment the screen turns green.\nFive rounds.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _start,
                child: const Text('Start'),
              ),
            ],
          ),
        );
      case ReactionPhase.waiting:
        return _Stage(
          color: AppColors.waiting,
          onTap: _onTap,
          child: _CenterLabel(
            'Wait for green…',
            color: Colors.white,
          ),
        );
      case ReactionPhase.go:
        return _Stage(
          color: AppColors.correct,
          onTap: _onTap,
          child: _CenterLabel('TAP!', color: Colors.white),
        );
      case ReactionPhase.tooEarly:
        return _Stage(
          color: AppColors.wrong,
          onTap: _onTap,
          child: _CenterLabel('Too early!', color: Colors.white),
        );
      case ReactionPhase.roundDone:
        return _Stage(
          color: Theme.of(context).colorScheme.surfaceContainer,
          onTap: _onTap,
          child: _CenterLabel(
            '${_game.lastMs} ms',
            color: Theme.of(context).colorScheme.primary,
          ),
        );
      case ReactionPhase.done:
        return GameResultPanel(
          data: GameResultData(
            title: 'Result',
            score: _game.bestMs,
            scoreLabel: 'Best time (ms)',
            isNewBest: _newBest,
            stats: [
              ('Best', '${_game.bestMs} ms'),
              ('Average', '${_game.averageMs.round()} ms'),
              ('Attempts', _roundsDone),
              ('False starts', '${_game.falseStarts}'),
            ],
          ),
          onPlayAgain: () {
            setState(() {
              _game.reset();
              _saved = false;
              _newBest = false;
            });
          },
          onHome: () => Navigator.of(context).maybePop(),
        );
    }
  }

  String get _roundsDone => '${_game.attempts}/${_game.rounds}';

}

class _Stage extends StatelessWidget {
  const _Stage({
    required this.color,
    required this.child,
    this.onTap,
  });

  final Color color;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(child: child),
      ),
    );
  }
}

class _CenterLabel extends StatelessWidget {
  const _CenterLabel(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    );
  }
}