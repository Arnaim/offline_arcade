import 'dart:math';

enum MemoryGridPhase { showing, input, done }

enum MemoryGridTapResult { ignored, correct, levelComplete, wrong }

/// Pure Memory Grid logic: pick a pattern, reveal it briefly, then check the
/// player's reproduction taps. No timers — the screen owns timing.
class MemoryGridGame {
  MemoryGridGame({Random? random, this.difficulty = 0}) : _random = random ?? Random();

  final Random _random;
  final int difficulty;

  int level = 1;
  MemoryGridPhase phase = MemoryGridPhase.showing;
  List<int> pattern = [];
  final Set<int> revealed = {};
  bool failed = false;
  int score = 0;
  bool get ordered => difficulty == 2 || level >= 6;
  bool get levelComplete => pattern.isNotEmpty && revealed.length == pattern.length;
  int get gridSize => min(6, (level >= 10 ? 6 : gridSizeFor(level)) + difficulty);
  Duration get revealDuration => ordered ? Duration(milliseconds: difficulty == 2 ? 2500 : 4000) : Duration(milliseconds: max(700, displayDurationFor(level).inMilliseconds - difficulty * 400));

  /// Grid side length for a level: 3×3 → 4×4 → 5×5.
  static int gridSizeFor(int level) => min(3 + (level - 1) ~/ 2, 5);

  static int cellCountFor(int level) {
    final s = gridSizeFor(level);
    return s * s;
  }

  /// How many cells to highlight at a level.
  static int highlightCountFor(int level) =>
      min(3 + (level - 1), cellCountFor(level) - 1);

  /// How long the pattern stays visible (shrinks as levels rise).
  static Duration displayDurationFor(int level) =>
      Duration(milliseconds: max(700, 3000 - (level - 1) * 200));

  /// Score gained for finishing a level.
  static int scoreForLevel(int level) => 100 * level + 50;

  void startLevel() {
    pattern = _pickDistinct(min(highlightCountFor(level) + difficulty, gridSize * gridSize - 1), gridSize * gridSize);
    revealed.clear();
    failed = false;
    phase = MemoryGridPhase.showing;
  }

  void beginInput() {
    if (phase == MemoryGridPhase.showing) {
      phase = MemoryGridPhase.input;
    }
  }

  List<int> _pickDistinct(int count, int max) {
    final indices = List<int>.generate(max, (i) => i)..shuffle(_random);
    return indices.take(count).toList();
  }

  MemoryGridTapResult tap(int index) {
    if (phase != MemoryGridPhase.input || levelComplete || index < 0 || index >= gridSize * gridSize) return MemoryGridTapResult.ignored;
    if (revealed.contains(index)) return MemoryGridTapResult.ignored;

    if (pattern.contains(index) && (!ordered || index == pattern[revealed.length])) {
      revealed.add(index);
      if (revealed.length == pattern.length) {
        score += scoreForLevel(level);
        return MemoryGridTapResult.levelComplete;
      }
      return MemoryGridTapResult.correct;
    }

    failed = true;
    phase = MemoryGridPhase.done;
    return MemoryGridTapResult.wrong;
  }

  /// Advances to the next level (called after a level-complete celebration).
  void advance() {
    level += 1;
    startLevel();
  }
}