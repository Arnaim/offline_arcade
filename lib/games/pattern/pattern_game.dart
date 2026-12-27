import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/widgets/shape_glyph.dart';

/// Rule behind a generated sequence.
enum PatternRuleType {
  alternate,
  pairs,
  cycle,
  numbers,
  size,
  rotation,
  colorCycle;

  static PatternRuleType forLevel(int level, Random random) {
    if (level <= 2) {
      return [alternate, pairs][random.nextInt(2)];
    }
    if (level <= 5) {
      return [cycle, numbers, colorCycle][random.nextInt(3)];
    }
    if (level <= 8) {
      return [rotation, size, numbers, cycle][random.nextInt(4)];
    }
    return [numbers, rotation, cycle, alternate][random.nextInt(4)];
  }
}

/// One symbol in a sequence: shape + color + size + rotation (+ optional
/// numeric label for the numbers rule).
class PatternItem {
  const PatternItem({
    required this.shape,
    required this.colorIndex,
    required this.size,
    required this.rotationDeg,
    this.number,
  });

  final GlyphShape shape;
  final int colorIndex;
  final double size;
  final double rotationDeg;
  final int? number;

  PatternItem copyWith({
    GlyphShape? shape,
    int? colorIndex,
    double? size,
    double? rotationDeg,
    int? number,
  }) =>
      PatternItem(
        shape: shape ?? this.shape,
        colorIndex: colorIndex ?? this.colorIndex,
        size: size ?? this.size,
        rotationDeg: rotationDeg ?? this.rotationDeg,
        number: number ?? this.number,
      );

  @override
  bool operator ==(Object other) =>
      other is PatternItem &&
      other.shape == shape &&
      other.colorIndex == colorIndex &&
      other.size == size &&
      other.rotationDeg == rotationDeg &&
      other.number == number;

  @override
  int get hashCode => Object.hash(shape, colorIndex, size, rotationDeg, number);
}

class PatternQuestion {
  const PatternQuestion({
    required this.sequence,
    required this.options,
    required this.answerIndex,
  });

  final List<PatternItem> sequence;
  final List<PatternItem> options;
  final int answerIndex;

  PatternItem get answer => options[answerIndex];
}

enum PatternAnswerResult { ignored, correct, wrong }

/// Pure Pattern logic: what comes next in the sequence?
class PatternGame {
  PatternGame({Random? random}) : _random = random ?? Random();

  final Random _random;

  int level = 1;
  int streak = 0;
  int bestStreak = 0;
  int correct = 0;
  int score = 0;
  int lives = 3;
  bool finished = false;
  PatternQuestion? current;

  static const _palette = [
    Color(0xFF5B67E0),
    Color(0xFF2E9E6B),
    Color(0xFFD9534F),
    Color(0xFFB8860B),
  ];

  static Color colorFor(int index) => _palette[index % _palette.length];

  static int pointsFor(int level, int streak) =>
      100 + level * 20 + (streak >= 3 ? 50 : 0);

  PatternQuestion generate() {
    final type = PatternRuleType.forLevel(level, _random);
    switch (type) {
      case PatternRuleType.alternate:
        current = _alternate();
      case PatternRuleType.pairs:
        current = _pairs();
      case PatternRuleType.cycle:
        current = _cycle();
      case PatternRuleType.numbers:
        current = _numbers();
      case PatternRuleType.size:
        current = _size();
      case PatternRuleType.rotation:
        current = _rotation();
      case PatternRuleType.colorCycle:
        current = _colorCycle();
    }
    return current!;
  }

  PatternQuestion _alternate() {
    final a = _baseItem();
    final b = _baseItemWith(_shapeOtherThan([a.shape]));
    // a, b, a, b, a → next is b.
    return _question(
      [a, b, a, b, a],
      b,
      [b, a, _otherShapeItem([a.shape, b.shape]), _otherShapeItem([a.shape, b.shape])],
    );
  }

  PatternQuestion _pairs() {
    final a = _baseItem();
    final b = _baseItemWith(_shapeOtherThan([a.shape]));
    return _question(
      [a, a, b, b, a, a],
      b,
      [b, a, _otherShapeItem([a.shape, b.shape]), _otherShapeItem([a.shape, b.shape])],
    );
  }

  PatternQuestion _cycle() {
    final x = _baseItem();
    final y = _baseItemWith(_shapeOtherThan([x.shape]));
    final z = _baseItemWith(_shapeOtherThan([x.shape, y.shape]));
    return _question(
      [x, y, z, x, y, z],
      x,
      [x, y, z, _otherShapeItem([x.shape, y.shape, z.shape])],
    );
  }

  PatternQuestion _numbers() {
    final hard = level >= 5;
    final diff = hard ? 2 + _random.nextInt(6) : 1 + _random.nextInt(4);
    final start = 1 + _random.nextInt(hard ? 6 : 5);
    final squares = hard && _random.nextBool();
    final growing = !squares && level >= 7 && _random.nextBool();
    late List<int> seq;
    late int answer;
    if (squares) {
      final base = 1 + _random.nextInt(3);
      seq = List.generate(4, (i) => (base + i) * (base + i));
      answer = (base + 4) * (base + 4);
    } else if (growing) {
      seq = List.generate(5, (i) => start + diff * i * (i + 1) ~/ 2);
      answer = start + diff * 15;
    } else {
      seq = List.generate(5, (i) => start + i * diff);
      answer = seq.last + diff;
    }
    final base = _baseItem();
    final items = seq
        .map((n) => base.copyWith(number: n))
        .toList(growable: false);
    final options = _numberOptions(answer);
    return _question(
      items,
      options.firstWhere((o) => o.number == answer),
      options,
    );
  }

  PatternQuestion _size() {
    final base = _baseItem();
    final items = [0.55, 0.75, 0.95, 1.15]
        .map((s) => base.copyWith(size: s))
        .toList(growable: false);
    final answer = base.copyWith(size: 1.35);
    return _question(
      items,
      answer,
      [
        answer,
        base.copyWith(size: 0.4),
        base.copyWith(size: 0.85),
        base.copyWith(size: 1.0),
      ],
    );
  }

  PatternQuestion _rotation() {
    final base = _baseItemWith(GlyphShape.triangle);
    final step = level >= 8 ? 45.0 : 90.0;
    final items = [0.0, step, step * 2, step * 3]
        .map((r) => base.copyWith(rotationDeg: r))
        .toList(growable: false);
    final answer = base.copyWith(rotationDeg: step * 4 % 360);
    return _question(
      items,
      answer,
      [
        answer,
        base.copyWith(rotationDeg: step),
        base.copyWith(rotationDeg: step * 2),
        base.copyWith(rotationDeg: step * 3),
      ],
    );
  }

  PatternQuestion _colorCycle() {
    final start = _random.nextInt(4);
    final base = _baseItem();
    final items = List.generate(
      5,
      (i) => base.copyWith(colorIndex: (start + i) % 4),
    );
    final answer = base.copyWith(colorIndex: (start + 1) % 4);
    return _question(
      items,
      answer,
      [
        answer,
        base.copyWith(colorIndex: start % 4),
        base.copyWith(colorIndex: (start + 2) % 4),
        base.copyWith(colorIndex: (start + 3) % 4),
      ],
    );
  }

  PatternQuestion _question(
    List<PatternItem> sequence,
    PatternItem answer,
    List<PatternItem> options,
  ) {
    // Deduplicate by visual equality (shape + color + size + rotation +
    // number), then top up with random items until there are exactly four
    // visually distinct choices. The answer is always first in the seed.
    final unique = <PatternItem>[];
    final seen = <PatternItem>{};
    for (final item in options) {
      if (seen.add(item)) unique.add(item);
    }
    var guard = 0;
    while (unique.length < 4 && guard < 300) {
      guard++;
      final candidate = _baseItem();
      if (seen.add(candidate)) unique.add(candidate);
    }
    unique.shuffle(_random);
    return PatternQuestion(
      sequence: sequence,
      options: unique,
      answerIndex: unique.indexOf(answer),
    );
  }

  List<PatternItem> _numberOptions(int answer) {
    final wrongs = <int>{
      answer + 1,
      answer + 2,
      answer + 3,
      answer - 1,
      answer - 2,
      answer + 10,
    }.where((n) => n > 0 && n != answer).toList();
    return <PatternItem>[
      _baseItem().copyWith(number: answer),
      ...wrongs.take(3).map((n) => _baseItem().copyWith(number: n)),
    ];
  }

  GlyphShape _shape() =>
      GlyphShape.values[_random.nextInt(GlyphShape.values.length)];

  GlyphShape _shapeOtherThan(List<GlyphShape> avoid) {
    final pool =
        GlyphShape.values.where((s) => !avoid.contains(s)).toList();
    if (pool.isEmpty) return _shape();
    return pool[_random.nextInt(pool.length)];
  }

  /// One item whose shape differs from every shape in [avoid].
  PatternItem _otherShapeItem(List<GlyphShape> avoid) {
    final pool =
        GlyphShape.values.where((s) => !avoid.contains(s)).toList();
    if (pool.isEmpty) return _baseItem();
    return _baseItemWith(pool[_random.nextInt(pool.length)]);
  }

  PatternItem _baseItem() => _baseItemWith(_shape());

  PatternItem _baseItemWith(GlyphShape shape) =>
      PatternItem(shape: shape, colorIndex: _random.nextInt(4), size: 1, rotationDeg: 0);

  PatternAnswerResult answer(int optionIndex) {
    if (finished || current == null || optionIndex < 0 || optionIndex >= current!.options.length) return PatternAnswerResult.ignored;
    final correctPick = optionIndex == current!.answerIndex;
    if (correctPick) {
      streak++;
      bestStreak = max(bestStreak, streak);
      correct++;
      score += pointsFor(level, streak);
      level = (correct ~/ 2) + 1;
      generate();
      return PatternAnswerResult.correct;
    }
    streak = 0;
    lives--;
    if (lives == 0) finished = true;
    generate();
    return PatternAnswerResult.wrong;
  }
}