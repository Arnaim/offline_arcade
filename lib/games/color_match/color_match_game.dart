import 'dart:math';

import 'package:flutter/material.dart';

/// The four colors used by the Stroop-style game.
enum ColorName {
  red('RED', Color(0xFFD64545)),
  green('GREEN', Color(0xFF2E9E6B)),
  blue('BLUE', Color(0xFF3D6DE0)),
  yellow('YELLOW', Color(0xFFB8860B));

  const ColorName(this.label, this.color);

  final String label;
  final Color color;
}

/// What the player must answer with for a question.
enum ColorMatchRule { ink, word }

class ColorMatchQuestion {
  const ColorMatchQuestion({
    required this.word,
    required this.ink,
    required this.rule,
  });

  /// The word displayed (e.g. the string "RED").
  final ColorName word;

  /// The color the word is rendered in.
  final ColorName ink;

  final ColorMatchRule rule;

  /// Correct answer for this question.
  ColorName get answer => rule == ColorMatchRule.ink ? ink : word;
}

/// Pure Color Match logic: a 30-second Stroop session with combo scoring.
class ColorMatchGame {
  ColorMatchGame({
    this.sessionMs = 30000,
    Random? random,
  })  : _random = random ?? Random(),
        remainingMs = sessionMs;

  final int sessionMs;
  final Random _random;

  int remainingMs;
  int score = 0;
  int combo = 0;
  int bestCombo = 0;
  int answered = 0;
  int correct = 0;
  bool finished = false;
  ColorMatchQuestion? current;

  /// Likelihood of a congruent question (word matches ink).
  static const _congruentChance = 0.22;

  /// Chance the rule asks for the ink color rather than the word.
  static const _inkRuleChance = 0.65;

  /// Points for a correct answer, growing with the combo (cap ×10).
  static int pointsFor(int combo) => 10 + min(combo - 1, 9) * 2;

  ColorMatchQuestion nextQuestion() {
    final word = ColorName.values[_random.nextInt(ColorName.values.length)];
    final congruent = _random.nextDouble() < _congruentChance;
    final alternatives = ColorName.values.where((c) => c != word).toList();
    final ink = congruent ? word : alternatives[_random.nextInt(alternatives.length)];
    final rule = _random.nextDouble() < (answered >= 12 ? 0.5 : _inkRuleChance)
        ? ColorMatchRule.ink
        : ColorMatchRule.word;
    current = ColorMatchQuestion(word: word, ink: ink, rule: rule);
    return current!;
  }

  /// Answers with a color. Returns points gained (0 when wrong).
  int answer(ColorName picked) {
    if (finished || current == null) return 0;
    answered++;
    if (picked == current!.answer) {
      correct++;
      combo++;
      bestCombo = max(bestCombo, combo);
      final points = pointsFor(combo);
      score += points;
      nextQuestion();
      return points;
    }
    combo = 0;
    remainingMs = max(0, remainingMs - 2000);
    if (remainingMs == 0) {
      finished = true;
    } else {
      nextQuestion();
    }
    return 0;
  }

  /// Called by the screen's timer; finishes the session at zero.
  void tick(int deltaMs) {
    remainingMs = max(0, remainingMs - deltaMs);
    if (remainingMs == 0) finished = true;
  }

  double get accuracy => answered == 0 ? 0 : correct / answered;
}