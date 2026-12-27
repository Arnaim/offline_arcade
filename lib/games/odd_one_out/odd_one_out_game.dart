import 'dart:math';

import '../../core/widgets/shape_glyph.dart';

/// The property in which the odd item differs from the rest.
enum OddType { shape, size, rotation, shade, number, pattern }

/// Render parameters for one grid item. The odd item differs in exactly one
/// field (per [OddType]); the rest share identical base values.
class OddItemSpec {
  const OddItemSpec({
    required this.shape,
    required this.scale,
    required this.rotationDeg,
    required this.opacity,
    required this.digit,
    required this.split,
  });

  final GlyphShape shape;
  final double scale;
  final double rotationDeg;
  final double opacity;
  final int digit;
  final bool split;
}

enum OddTapResult { ignored, correct, wrong }

/// Pure Odd One Out logic: find the one visually different item in a grid.
class OddOneOutGame {
  OddOneOutGame({Random? random}) : _random = random ?? Random();

  final Random _random;

  int level = 1;
  int lives = 3;
  int score = 0;
  bool finished = false;
  int oddIndex = -1;
  OddType type = OddType.shape;
  List<OddItemSpec> items = [];

  static int gridSizeFor(int level) => min(2 + (level - 1) ~/ 2, 5);

  int get cellCount => gridSizeFor(level) * gridSizeFor(level);

  /// 1.0 at level 1 → 0.25 at high levels; controls how subtle differences are.
  double get subtlety => max(0.25, 1.0 - (level - 1) * 0.08);

  void generate() {
    type = OddType.values[_random.nextInt(OddType.values.length)];
    final base = _baseSpec();
    final count = cellCount;
    items = List.generate(count, (_) => base);
    oddIndex = _random.nextInt(count);
    items[oddIndex] = _oddSpec(base);
  }

  OddItemSpec _baseSpec() => OddItemSpec(
        shape: type == OddType.rotation ? GlyphShape.triangle : GlyphShape.values[_random.nextInt(GlyphShape.values.length)],
        scale: 1.0,
        rotationDeg: 0,
        opacity: 1.0,
        digit: 1 + _random.nextInt(9),
        split: false,
      );

  OddItemSpec _oddSpec(OddItemSpec base) {
    final s = subtlety;
    switch (type) {
      case OddType.shape:
        final others = GlyphShape.values
            .where((v) => v != base.shape)
            .toList();
        return _copy(base, shape: others[_random.nextInt(others.length)]);
      case OddType.size:
        // Odd one is visibly smaller; the gap narrows as levels rise.
        return _copy(base, scale: 1 - (0.12 + s * 0.30));
      case OddType.rotation:
        return _copy(base, rotationDeg: 15 + s * 30);
      case OddType.shade:
        return _copy(base, opacity: 1 - (0.25 + s * 0.35));
      case OddType.number:
        final others = List.generate(9, (i) => i + 1)
            .where((d) => d != base.digit)
            .toList();
        return _copy(base, digit: others[_random.nextInt(others.length)]);
      case OddType.pattern:
        return _copy(base, split: true);
    }
  }

  OddItemSpec _copy(
    OddItemSpec base, {
    GlyphShape? shape,
    double? scale,
    double? rotationDeg,
    double? opacity,
    int? digit,
    bool? split,
  }) =>
      OddItemSpec(
        shape: shape ?? base.shape,
        scale: scale ?? base.scale,
        rotationDeg: rotationDeg ?? base.rotationDeg,
        opacity: opacity ?? base.opacity,
        digit: digit ?? base.digit,
        split: split ?? base.split,
      );

  OddTapResult tap(int index) {
    if (finished || index < 0 || index >= items.length) return OddTapResult.ignored;
    if (index == oddIndex) {
      score += 100 * level;
      level++;
      generate();
      return OddTapResult.correct;
    }
    lives--;
    if (lives == 0) finished = true;
    return OddTapResult.wrong;
  }
}