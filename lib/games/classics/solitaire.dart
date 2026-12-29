import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

/// Klondike: stock, waste, four suit foundations and seven tableau piles.
class SolitaireEngine extends ArcadeEngine {
  SolitaireEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<int> stock = [], waste = [], faceDown = [];
  List<List<int>> tableau = [], foundations = [];
  int moves = 0, drawCount = 1;
  (String, int, int)? selected;
  final List<String> _undo = [];
  static const suits = ['♣', '♦', '♥', '♠'];
  static const suitNames = ['clubs', 'diamonds', 'hearts', 'spades'];
  static int rank(int card) => card % 13 + 1;
  static int suit(int card) => card ~/ 13;
  static bool red(int card) => suit(card) == 1 || suit(card) == 2;
  static String rankName(int c) => switch (rank(c)) {
    1 => 'A',
    11 => 'J',
    12 => 'Q',
    13 => 'K',
    final n => '$n',
  };
  static String name(int card) =>
      '${rankName(card)} of ${suitNames[suit(card)]}';
  @override
  String get id => 'solitaire';
  @override
  String get title => 'Solitaire';
  @override
  String get instruction =>
      'Klondike: tap a face-up card or stack, then its destination. Build alternating-color descending stacks; kings fill empty columns. Collect A–K by suit. Tap the stock to draw or recycle.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFFFE0A1);
  @override
  String get status =>
      '${foundations.fold<int>(0, (n, p) => n + p.length)}/52 home • Stock ${stock.length} • Draw $drawCount';
  @override
  List<String> get controls => [
    'Undo',
    'Auto home',
    if (moves == 0) 'Draw $drawCount',
  ];
  @override
  List<(String, String)> get resultStats => [('Moves', '$moves')];
  @override
  void reset() {
    stock = List.generate(52, (i) => i)..shuffle(random);
    waste = [];
    tableau = List.generate(7, (_) => []);
    faceDown = List.generate(7, (i) => i);
    foundations = List.generate(4, (_) => []);
    for (var col = 0; col < 7; col++) {
      for (var n = 0; n <= col; n++) {
        tableau[col].add(stock.removeLast());
      }
    }
    moves = 0;
    selected = null;
    _undo.clear();
    score = 0;
    stage = 1;
    finished = false;
    won = false;
  }

  void _remember() {
    _undo.add(save());
    if (_undo.length > 40) {
      _undo.removeAt(0);
    }
  }

  bool draw() {
    if (finished || (stock.isEmpty && waste.isEmpty)) {
      return false;
    }
    _remember();
    selected = null;
    if (stock.isEmpty) {
      stock = waste.reversed.toList();
      waste = [];
    } else {
      for (var i = 0; i < drawCount && stock.isNotEmpty; i++) {
        waste.add(stock.removeLast());
      }
    }
    moves++;
    return true;
  }

  List<int> _source((String, int, int) from) {
    final (kind, col, index) = from;
    if (kind == 'waste') {
      return waste.isEmpty ? [] : [waste.last];
    }
    if (kind == 'home') {
      return col >= 0 && col < 4 && foundations[col].isNotEmpty
          ? [foundations[col].last]
          : [];
    }
    if (kind != 'tableau' ||
        col < 0 ||
        col >= 7 ||
        index < faceDown[col] ||
        index >= tableau[col].length) {
      return [];
    }
    final cards = tableau[col].sublist(index);
    for (var i = 1; i < cards.length; i++) {
      if (rank(cards[i - 1]) != rank(cards[i]) + 1 ||
          red(cards[i - 1]) == red(cards[i])) {
        return [];
      }
    }
    return cards;
  }

  bool _legal((String, int, int) from, String to, int col) {
    final cards = _source(from);
    if (cards.isEmpty) {
      return false;
    }
    if (to == 'home') {
      if (col < 0 || col >= 4 || cards.length != 1 || from.$1 == 'home') {
        return false;
      }
      return suit(cards.first) == col &&
          rank(cards.first) == foundations[col].length + 1;
    }
    if (to != 'tableau' ||
        col < 0 ||
        col >= 7 ||
        (from.$1 == 'tableau' && from.$2 == col)) {
      return false;
    }
    final dest = tableau[col];
    return dest.isEmpty
        ? rank(cards.first) == 13
        : rank(dest.last) == rank(cards.first) + 1 &&
              red(dest.last) != red(cards.first);
  }

  bool move((String, int, int) from, String to, int col) {
    if (finished || !_legal(from, to, col)) {
      return false;
    }
    final cards = _source(from);
    _remember();
    switch (from.$1) {
      case 'waste':
        waste.removeLast();
        break;
      case 'home':
        foundations[from.$2].removeLast();
        break;
      case 'tableau':
        final pile = tableau[from.$2];
        pile.removeRange(from.$3, pile.length);
        if (pile.isNotEmpty && faceDown[from.$2] >= pile.length) {
          faceDown[from.$2] = pile.length - 1;
        }
        if (pile.isEmpty) {
          faceDown[from.$2] = 0;
        }
        break;
    }
    if (to == 'home') {
      foundations[col].add(cards.single);
    } else {
      tableau[col].addAll(cards);
    }
    selected = null;
    moves++;
    score = foundations.fold<int>(0, (n, p) => n + p.length) * 10;
    if (score == 520) {
      finished = true;
      won = true;
    }
    return true;
  }

  void autoHome() {
    final pick = selected;
    if (pick != null) {
      final cards = _source(pick);
      if (cards.length == 1 && move(pick, 'home', suit(cards.first))) {
        return;
      }
    }
    if (waste.isNotEmpty && move(('waste', 0, 0), 'home', suit(waste.last))) {
      return;
    }
    for (var col = 0; col < 7; col++) {
      if (tableau[col].isNotEmpty &&
          move(
            ('tableau', col, tableau[col].length - 1),
            'home',
            suit(tableau[col].last),
          )) {
        return;
      }
    }
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label == 'Undo' && _undo.isNotEmpty) {
      final data = _undo.removeLast();
      _restore(data, clearUndo: false);
    } else if (label == 'Auto home') {
      autoHome();
    } else if (label.startsWith('Draw ') && moves == 0) {
      drawCount = drawCount == 1 ? 3 : 1;
    }
  }

  Rect _top(int pos) => Rect.fromLTWH(2 + 14.0 * pos, 2, 12.5, 18);
  double _step(int col) =>
      math.min(5.7, 56 / (math.max(1, tableau[col].length - 1)));
  Rect _table(int col, int index) =>
      Rect.fromLTWH(2 + 14.0 * col, 24 + _step(col) * index, 12.5, 18);
  (String, int, int)? _at(Offset p) {
    if (_top(0).contains(p)) {
      return ('stock', 0, 0);
    }
    if (_top(1).contains(p)) {
      return ('waste', 0, 0);
    }
    for (var i = 0; i < 4; i++) {
      if (_top(i + 3).contains(p)) {
        return ('home', i, 0);
      }
    }
    for (var col = 0; col < 7; col++) {
      for (var i = tableau[col].length - 1; i >= 0; i--) {
        if (_table(col, i).contains(p)) {
          return ('tableau', col, i);
        }
      }
      if (tableau[col].isEmpty && _table(col, 0).contains(p)) {
        return ('tableau', col, 0);
      }
    }
    return null;
  }

  @override
  void tap(Offset p) {
    if (finished) {
      return;
    }
    final hit = _at(p);
    if (hit == null) {
      selected = null;
      return;
    }
    if (hit.$1 == 'stock') {
      draw();
      return;
    }
    if (selected == hit) {
      selected = null;
      return;
    }
    if (selected != null && move(selected!, hit.$1, hit.$2)) {
      return;
    }
    selected = _source(hit).isNotEmpty ? hit : null;
  }

  @override
  void drag(Offset from, Offset to) {
    if (finished) {
      return;
    }
    final a = _at(from), b = _at(to);
    if (a != null && b != null && a != b && move(a, b.$1, b.$2)) {
      return;
    }
    tap(to);
  }

  Rect _visible(int col, int i) {
    final r = _table(col, i);
    return i == tableau[col].length - 1
        ? r
        : Rect.fromLTWH(r.left, r.top, r.width, _step(col));
  }

  @override
  List<BoardTarget> get semanticTargets => [
    BoardTarget(_top(0), stock.isEmpty ? 'Recycle stock' : 'Draw cards'),
    BoardTarget(
      _top(1),
      waste.isEmpty ? 'Empty waste' : 'Waste: ${name(waste.last)}',
      selected: selected?.$1 == 'waste',
    ),
    for (var i = 0; i < 4; i++)
      BoardTarget(
        _top(i + 3),
        foundations[i].isEmpty
            ? 'Empty ${suitNames[i]} foundation'
            : 'Foundation: ${name(foundations[i].last)}',
        selected: selected?.$1 == 'home' && selected?.$2 == i,
      ),
    for (var col = 0; col < 7; col++) ...[
      if (tableau[col].isEmpty)
        BoardTarget(_table(col, 0), 'Empty column ${col + 1}'),
      for (var i = faceDown[col]; i < tableau[col].length; i++)
        BoardTarget(
          _visible(col, i),
          'Column ${col + 1}: ${name(tableau[col][i])}',
          selected: selected == ('tableau', col, i),
        ),
    ],
  ];
  void _card(
    Canvas c,
    Rect r,
    int? value, {
    bool back = false,
    bool active = false,
    String? empty,
  }) {
    PixelArt.rect(c, r, const Color(0xFF10101C));
    PixelArt.rect(
      c,
      r.deflate(.45),
      back
          ? const Color(0xFF5752A2)
          : value == null
          ? const Color(0xFF28394D)
          : const Color(0xFFFFF3D8),
    );
    if (back) {
      for (var i = 0; i < 3; i++) {
        PixelArt.rect(
          c,
          Rect.fromLTWH(r.left + 2, r.top + 3 + i * 4, r.width - 4, 1),
          const Color(0xFF958BE2),
        );
      }
    } else if (value != null) {
      final color = red(value)
          ? const Color(0xFFB72548)
          : const Color(0xFF25304A);
      PixelArt.label(
        c,
        '${rankName(value)}${suits[suit(value)]}',
        Offset(r.center.dx, r.top + 2.9),
        size: 3.6,
        color: color,
      );
      PixelArt.label(c, suits[suit(value)], r.center, size: 6, color: color);
    } else if (empty != null) {
      PixelArt.label(
        c,
        empty,
        r.center,
        size: 4.5,
        color: const Color(0xFFB9C6DF),
      );
    }
    if (active) {
      c.drawRect(
        r.deflate(.3),
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = .9,
      );
    }
  }

  @override
  void paint(Canvas c) {
    _card(c, _top(0), null, back: stock.isNotEmpty, empty: '↻');
    _card(
      c,
      _top(1),
      waste.isEmpty ? null : waste.last,
      active: selected?.$1 == 'waste',
    );
    for (var i = 0; i < 4; i++) {
      _card(
        c,
        _top(i + 3),
        foundations[i].isEmpty ? null : foundations[i].last,
        empty: suits[i],
        active: selected?.$1 == 'home' && selected?.$2 == i,
      );
    }
    for (var col = 0; col < 7; col++) {
      if (tableau[col].isEmpty) {
        _card(c, _table(col, 0), null, empty: 'K');
      }
      for (var i = 0; i < tableau[col].length; i++) {
        _card(
          c,
          _table(col, i),
          tableau[col][i],
          back: i < faceDown[col],
          active: selected == ('tableau', col, i),
        );
      }
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'stock': stock,
    'waste': waste,
    'tableau': tableau,
    'down': faceDown,
    'foundations': foundations,
    'moves': moves,
    'draw': drawCount,
  });
  bool _restore(String raw, {required bool clearUndo}) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final s = List<int>.from(m['stock']),
          w = List<int>.from(m['waste']),
          down = List<int>.from(m['down']);
      final t = (m['tableau'] as List).map((p) => List<int>.from(p)).toList(),
          f = (m['foundations'] as List).map((p) => List<int>.from(p)).toList();
      final n = m['moves'] as int, d = m['draw'] as int;
      if (m['v'] != 1 ||
          t.length != 7 ||
          down.length != 7 ||
          f.length != 4 ||
          n < 0 ||
          ![1, 3].contains(d)) {
        return false;
      }
      final all = [...s, ...w, ...t.expand((p) => p), ...f.expand((p) => p)];
      if (all.length != 52 ||
          all.toSet().length != 52 ||
          all.any((c) => c < 0 || c > 51)) {
        return false;
      }
      for (var i = 0; i < 7; i++) {
        if (down[i] < 0 ||
            (t[i].isEmpty ? down[i] != 0 : down[i] >= t[i].length)) {
          return false;
        }
        for (var j = down[i] + 1; j < t[i].length; j++) {
          if (rank(t[i][j - 1]) != rank(t[i][j]) + 1 ||
              red(t[i][j - 1]) == red(t[i][j])) {
            return false;
          }
        }
      }
      for (var i = 0; i < 4; i++) {
        for (var j = 0; j < f[i].length; j++) {
          if (suit(f[i][j]) != i || rank(f[i][j]) != j + 1) {
            return false;
          }
        }
      }
      stock = s;
      waste = w;
      faceDown = down;
      tableau = t;
      foundations = f;
      moves = n;
      drawCount = d;
      selected = null;
      if (clearUndo) {
        _undo.clear();
      }
      score = f.fold<int>(0, (c, p) => c + p.length) * 10;
      stage = 1;
      finished = score == 520;
      won = finished;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  bool restore(String data) => _restore(data, clearUndo: true);
}
