import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'standard_deck.dart';

class MemoryCardsEngine extends ArcadeEngine {
  MemoryCardsEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<int> cards = [];
  Set<int> matched = {};
  int first = -1, second = -1, moves = 0, difficulty = 1;
  double revealLeft = 0;
  int get columns => difficulty == 2 ? 6 : 4;
  int get rows => [3, 4, 4][difficulty];
  @override
  bool get realtime => true;
  @override
  String get id => 'memory_cards';
  @override
  String get title => 'Memory Cards';
  @override
  String get instruction =>
      'Flip two cards at a time and remember their positions. Matching cards stay face up. Find every pair in as few tries as possible.';
  @override
  String get environment => 'lab';
  @override
  Color get accent => const Color(0xFFBA8BFF);
  @override
  String get status =>
      '${matched.length ~/ 2}/${cards.length ~/ 2} pairs • $moves tries';
  @override
  List<String> get controls =>
      moves == 0 && first < 0 ? ['Size: $columns×$rows'] : [];
  @override
  List<(String, String)> get resultStats => [('Tries', '$moves')];
  @override
  void reset() {
    final deck = StandardDeck.shuffled(random)
        .take(columns * rows ~/ 2)
        .toList();
    cards = [...deck, ...deck]..shuffle(random);
    matched = {};
    first = -1;
    second = -1;
    moves = 0;
    revealLeft = 0;
    score = 0;
    stage = difficulty + 1;
    finished = false;
    won = false;
  }

  Rect cell(int i) =>
      PixelArt.cell(i ~/ columns, i % columns, rows, columns, inset: 1.0);
  bool flip(int i) {
    if (finished ||
        i < 0 ||
        i >= cards.length ||
        matched.contains(i) ||
        first == i ||
        second >= 0) {
      return false;
    }
    if (first < 0) {
      first = i;
      return true;
    }
    second = i;
    moves++;
    if (cards[first] == cards[second]) {
      matched.addAll([first, second]);
      first = -1;
      second = -1;
      score = math.max(0, matched.length * 50 - moves * 2);
      if (matched.length == cards.length) {
        finished = true;
        won = true;
      }
    } else {
      revealLeft = .8;
    }
    return true;
  }

  @override
  void tick(double seconds) {
    if (second >= 0) {
      revealLeft -= seconds;
      if (revealLeft <= 0) {
        revealLeft = 0;
        first = -1;
        second = -1;
      }
    }
  }

  @override
  void tap(Offset p) {
    if (p.dx >= 0 && p.dx < 100 && p.dy >= 0 && p.dy < 100) {
      flip(
        (p.dy * rows / 100).floor() * columns + (p.dx * columns / 100).floor(),
      );
    }
  }

  @override
  void command(String label) {
    if (label.startsWith('Size:') && moves == 0 && first < 0) {
      difficulty = (difficulty + 1) % 3;
      reset();
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var i = 0; i < cards.length; i++)
      BoardTarget(
        cell(i),
        matched.contains(i)
            ? 'Matched card ${i + 1}: ${StandardDeck.name(cards[i])}'
            : i == first || i == second
            ? 'Revealed: ${StandardDeck.name(cards[i])}'
            : 'Face-down card ${i + 1}',
        selected: matched.contains(i) || i == first || i == second,
      ),
  ];
  @override
  void paint(Canvas c) {
    for (var i = 0; i < cards.length; i++) {
      final r = cell(i);
      final width = math.min(r.width, r.height * 27 / 34);
      final card = Rect.fromCenter(
        center: r.center,
        width: width,
        height: width * 34 / 27,
      );
      final up = matched.contains(i) || i == first || i == second;
      StandardDeck.draw(
        c,
        card,
        up ? cards[i] : null,
        selected: matched.contains(i),
      );
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'cards': cards,
    'matched': matched.toList(),
    'first': first,
    'second': second,
    'moves': moves,
    'left': revealLeft,
    'difficulty': difficulty,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final b = List<int>.from(m['cards']), done = List<int>.from(m['matched']);
      final f = m['first'] as int,
          s = m['second'] as int,
          n = m['moves'] as int,
          d = m['difficulty'] as int;
      final l = (m['left'] as num).toDouble();
      if (m['v'] != 1 ||
          d < 0 ||
          d > 2 ||
          b.length != [12, 16, 24][d] ||
          b.any((v) => v < 0 || v >= 52) ||
          b.toSet().any((v) => b.where((c) => c == v).length != 2) ||
          done.toSet().length != done.length ||
          done.any((v) => v < 0 || v >= b.length) ||
          done.length == b.length ||
          f < -1 ||
          f >= b.length ||
          s < -1 ||
          s >= b.length ||
          done.contains(f) ||
          done.contains(s) ||
          (s >= 0 &&
              (f < 0 ||
                  f == s ||
                  b[f] == b[s] ||
                  !l.isFinite ||
                  l <= 0 ||
                  l > .8)) ||
          n < 0) {
        return false;
      }
      for (final i in done) {
        if (!done.any((j) => i != j && b[j] == b[i])) {
          return false;
        }
      }
      cards = b;
      matched = done.toSet();
      first = f;
      second = s;
      moves = n;
      difficulty = d;
      revealLeft = s >= 0 ? l : 0;
      score = math.max(0, matched.length * 50 - moves * 2);
      stage = d + 1;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
