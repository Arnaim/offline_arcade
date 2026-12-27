import 'dart:async';
import 'dart:math';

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
  bool _saving = false;
  bool _targetMode = false;
  final _random = Random();
  Alignment _targetPosition = Alignment.center;
  String get _scoreId => _targetMode ? 'reaction_target' : ReactionScreen.gameId;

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
        setState(() {
          _targetPosition = Alignment(_random.nextDouble() * 1.6 - 0.8, _random.nextDouble() * 1.6 - 0.8);
        });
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
      _saving = true;
      final isNewBest = await LocalStorage.instance.updateBestScore(
        _scoreId,
        _game.bestMs,
        lowerIsBetter: true,
      );
      await LocalStorage.instance.recordSession(ReactionScreen.gameId, score: _game.bestMs, newBest: isNewBest, mode: _targetMode ? 'target' : 'classic');
      _bestMs = LocalStorage.instance.getBestScore(_scoreId);
      _saving = false;
      _newBest = isNewBest;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final bestLabel =
        _bestMs != null ? 'Best $_bestMs ms' : null;
    return GameScaffold(
      paused: manualPaused,
      onPauseToggle: (!_game.isComplete) ? toggleManualPause : null,
      pauseMessage: 'Reaction trials restart after a pause to keep timings fair.',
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
          child: SingleChildScrollView(padding: const EdgeInsets.all(10), child: Column(
            mainAxisSize: MainAxisSize.min,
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
                _targetMode ? 'Tap the green target when it appears.\nFive rounds.' : 'Tap the moment the screen turns green.\nFive rounds.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                for (final target in [false, true])
                  ChoiceChip(label: Text(target ? 'Random target' : 'Classic'), selected: _targetMode == target, onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _targetMode = target;
                        _bestMs = LocalStorage.instance.getBestScore(_scoreId);
                      });
                    }
                  }),
              ]),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _start,
                child: const Text('Start'),
              ),
            ],
          )),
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
        if (_targetMode) {
          return _Stage(color: Theme.of(context).colorScheme.surfaceContainer, child: Align(
            alignment: _targetPosition, child: FilledButton(onPressed: _onTap,
              style: FilledButton.styleFrom(backgroundColor: AppColors.correct, foregroundColor: Colors.black, minimumSize: const Size(76,76), shape: const CircleBorder()),
              child: const Icon(Icons.gps_fixed, size: 32)),
          ));
        }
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
            if (_saving) return;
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