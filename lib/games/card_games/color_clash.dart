import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

/// Original unbranded color-and-rank shedding game. Four seats, local or CPU.
/// Draw-and-pass variant, no stacking, legal Wild Four enforced automatically.
class ColorClashEngine extends ArcadeEngine {
  ColorClashEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  static const colors = [
    Color(0xFFD84A79),
    Color(0xFF2BAF8F),
    Color(0xFF4986DC),
    Color(0xFFE6B54D),
  ];
  static const colorNames = ['Rose', 'Mint', 'Blue', 'Gold'];
  List<int> deck = [], discard = [];
  List<List<int>> hands = [];
  int turn = 0,
      direction = 1,
      active = 0,
      winner = -1,
      moves = 0,
      humans = 1,
      page = 0;
  int? pendingWild;
  bool calledLast = false, handoff = false;
  String note = 'Match color or symbol';
  static int color(int id) => id >= 100 ? -1 : id ~/ 25;
  static int rank(int id) => id >= 104
      ? 14
      : id >= 100
      ? 13
      : ((id % 25) + 1) ~/ 2;
  static String symbol(int id) => switch (rank(id)) {
    10 => 'SKIP',
    11 => 'REV',
    12 => '+2',
    13 => 'WILD',
    14 => '+4',
    final r => '$r',
  };
  static String cardName(int id) =>
      color(id) < 0 ? symbol(id) : '${colorNames[color(id)]} ${symbol(id)}';
  @override
  String get id => 'color_clash';
  @override
  String get title => 'Color Clash';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFF472B6);
  @override
  String get instruction =>
      'Match the top card by color or number/action, or play a wild. Skip, reverse and draw cards affect the next turn. Wild +4 requires no matching-color card. Draw passes. Say Last card before dropping to one card, or draw two. First empty hand wins.';
  @override
  String get status => handoff
      ? 'Pass device to P${turn + 1} • Cards hidden'
      : pendingWild != null
      ? 'Choose a color'
      : 'P${turn + 1} • ${colorNames[active]} • $note';
  @override
  String? get resultTitle => humans > 1
      ? 'PLAYER ${winner + 1} WINS'
      : winner == 0
      ? 'VICTORY'
      : 'CPU WINS';
  @override
  bool? get recordedWin => humans > 1 ? null : won;
  @override
  List<(String, String)> get resultStats => [('Turns', '$moves')];
  @override
  List<String> get controls => turn >= humans
      ? ['Continue CPU turns']
      : handoff
      ? ['Ready P${turn + 1}', if (moves == 0) 'Humans: $humans']
      : pendingWild != null
      ? [...colorNames, 'Cancel']
      : [
          'Draw & pass',
          if (hands[turn].length == 2 && !calledLast) 'Last card',
          if (page > 0) 'Previous cards',
          if ((page + 1) * 10 < hands[turn].length) 'Next cards',
          if (moves == 0) 'Humans: $humans',
        ];
  @override
  void reset() {
    deck = List.generate(108, (i) => i)..shuffle(random);
    hands = List.generate(4, (_) => []);
    discard = [];
    for (var i = 0; i < 7; i++) {
      for (final hand in hands) {
        hand.add(deck.removeLast());
      }
    }
    final start = deck.indexWhere((id) => rank(id) < 10);
    discard.add(deck.removeAt(start));
    active = color(discard.last);
    turn = 0;
    direction = 1;
    winner = -1;
    moves = 0;
    page = 0;
    pendingWild = null;
    calledLast = false;
    handoff = humans > 1;
    note = 'Match color or symbol';
    finished = false;
    won = false;
    score = 0;
    stage = 1;
  }

  bool legalCard(int player, int card) {
    if (!hands[player].contains(card)) {
      return false;
    }
    final r = rank(card), c = color(card);
    if (r == 14) {
      return !hands[player].any((id) => color(id) == active);
    }
    return r == 13 || c == active || (r < 13 && rank(discard.last) == r);
  }

  void _draw(int p, int n) {
    for (var i = 0; i < n; i++) {
      if (deck.isEmpty && discard.length > 1) {
        final top = discard.removeLast();
        deck = discard..shuffle(random);
        discard = [top];
      }
      if (deck.isEmpty) {
        break;
      }
      hands[p].add(deck.removeLast());
    }
  }

  int _step(int from, int amount) => (from + direction * amount) % 4;
  void _advance(int amount) {
    turn = _step(turn, amount);
    page = 0;
    calledLast = false;
    pendingWild = null;
    handoff = humans > 1 && turn < humans;
  }

  bool playCard(int card, {int? wildColor}) {
    if (finished || handoff || !legalCard(turn, card)) {
      return false;
    }
    final r = rank(card);
    if (r >= 13 && (wildColor == null || wildColor < 0 || wildColor > 3)) {
      pendingWild = card;
      return true;
    }
    final previous = turn;
    hands[turn].remove(card);
    discard.add(card);
    active = r >= 13 ? wildColor! : color(card);
    moves++;
    if (hands[turn].isEmpty) {
      finished = true;
      winner = turn;
      won = turn == 0;
      pendingWild = null;
      score = won ? 1000 : math.max(0, 300 - hands[0].length * 10);
      return true;
    }
    if (hands[turn].length == 1 && !calledLast) {
      _draw(turn, 2);
      note = 'P${turn + 1} missed Last card +2';
    } else {
      note = 'P${turn + 1}: ${symbol(card)}';
    }
    if (r == 11) {
      direction = -direction;
      _advance(1);
    } else if (r == 10) {
      _advance(2);
    } else if (r == 12 || r == 14) {
      _draw(_step(previous, 1), r == 12 ? 2 : 4);
      _advance(2);
    } else {
      _advance(1);
    }
    return true;
  }

  void drawPass() {
    if (finished || handoff || pendingWild != null) {
      return;
    }
    _draw(turn, 1);
    moves++;
    note = 'P${turn + 1} drew';
    _advance(1);
  }

  void _computer() {
    var guard = 0;
    while (!finished && turn >= humans && guard++ < 12) {
      handoff = false;
      final legal = hands[turn].where((c) => legalCard(turn, c)).toList();
      if (legal.isEmpty) {
        drawPass();
        continue;
      }
      legal.sort((a, b) => rank(b).compareTo(rank(a)));
      final card = legal.first;
      calledLast = hands[turn].length == 2;
      final counts = [
        for (var i = 0; i < 4; i++)
          hands[turn].where((c) => color(c) == i).length,
      ];
      final bestColor = counts.indexOf(counts.reduce(math.max));
      playCard(card, wildColor: rank(card) >= 13 ? bestColor : null);
    }
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label.startsWith('Humans:') && moves == 0) {
      humans = humans == 1
          ? 2
          : humans == 2
          ? 4
          : 1;
      handoff = humans > 1;
      return;
    }
    if (label.startsWith('Ready P')) {
      handoff = false;
      return;
    }
    if (turn >= humans) {
      _computer();
      return;
    }
    if (handoff) {
      return;
    }
    if (label == 'Cancel' && pendingWild != null) {
      pendingWild = null;
      return;
    }
    if (pendingWild != null) {
      final i = colorNames.indexOf(label);
      if (i >= 0) {
        playCard(pendingWild!, wildColor: i);
        _computer();
      }
      return;
    }
    if (label == 'Draw & pass') {
      drawPass();
      _computer();
    } else if (label == 'Last card' && hands[turn].length == 2) {
      calledLast = true;
      note = 'Last card called';
    } else if (label == 'Previous cards' && page > 0) {
      page--;
    } else if (label == 'Next cards' && (page + 1) * 10 < hands[turn].length) {
      page++;
    }
  }

  Rect cardRect(int i) =>
      Rect.fromLTWH(2 + (i % 5) * 19.5, 46 + (i ~/ 5) * 26.0, 17.8, 24);
  List<int> get visible => handoff || turn >= humans
      ? []
      : hands[turn].skip(page * 10).take(10).toList();
  @override
  void tap(Offset p) {
    if (finished || handoff || pendingWild != null || turn >= humans) {
      return;
    }
    final cards = visible;
    for (var i = 0; i < cards.length; i++) {
      if (cardRect(i).contains(p)) {
        playCard(cards[i]);
        if (pendingWild == null) {
          _computer();
        }
        return;
      }
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var i = 0; i < visible.length; i++)
      BoardTarget(
        cardRect(i),
        '${cardName(visible[i])}, ${legalCard(turn, visible[i]) ? 'playable' : 'not playable'}',
      ),
  ];
  void _card(Canvas c, Rect r, int id, {bool playable = true}) {
    final col = color(id);
    PixelArt.rect(c, r, const Color(0xFF10101C));
    PixelArt.rect(
      c,
      r.deflate(.6),
      col < 0 ? const Color(0xFF554C81) : colors[col],
    );
    PixelArt.rect(c, r.deflate(2.2), const Color(0xFF20213E));
    PixelArt.label(
      c,
      symbol(id),
      r.center,
      size: symbol(id).length > 2 ? 3.2 : 7,
      color: Colors.white,
    );
    if (col >= 0) {
      PixelArt.label(
        c,
        colorNames[col][0],
        Offset(r.left + 3, r.top + 3),
        size: 3,
        color: Colors.white,
      );
    }
    if (!playable) {
      PixelArt.rect(c, r, const Color(0x88000000));
    }
  }

  @override
  void paint(Canvas c) {
    for (var p = 0; p < 4; p++) {
      final r = Rect.fromLTWH(2 + p * 24.5, 2, 22, 10);
      PixelArt.tile(c, r, p == turn ? colors[active] : const Color(0xFF35435D));
      PixelArt.label(
        c,
        'P${p + 1} ${hands[p].length}',
        r.center,
        size: 3.5,
        color: Colors.white,
      );
    }
    _card(c, const Rect.fromLTWH(38, 16, 22, 27), discard.last);
    PixelArt.label(
      c,
      'Deck ${deck.length}',
      const Offset(18, 30),
      size: 4,
      color: Colors.white,
    );
    PixelArt.rect(c, const Rect.fromLTWH(68, 20, 30, 20), colors[active]);
    PixelArt.label(
      c,
      colorNames[active],
      const Offset(83, 30),
      size: 4,
      color: const Color(0xFF10101C),
    );
    if (handoff) {
      PixelArt.label(
        c,
        'HAND HIDDEN',
        const Offset(50, 66),
        size: 8,
        color: Colors.white,
      );
      return;
    }
    final cards = visible;
    for (var i = 0; i < cards.length; i++) {
      _card(c, cardRect(i), cards[i], playable: legalCard(turn, cards[i]));
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'deck': deck,
    'discard': discard,
    'hands': hands,
    'turn': turn,
    'direction': direction,
    'active': active,
    'moves': moves,
    'humans': humans,
    'pending': pendingWild,
    'called': calledLast,
    'handoff': handoff,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final d = List<int>.from(m['deck']),
          discarded = List<int>.from(m['discard']),
          h = (m['hands'] as List).map((v) => List<int>.from(v)).toList();
      final t = m['turn'] as int,
          dir = m['direction'] as int,
          a = m['active'] as int,
          n = m['moves'] as int,
          hum = m['humans'] as int,
          p = m['pending'] as int?,
          called = m['called'] as bool,
          hidden = m['handoff'] as bool;
      final all = [...d, ...discarded, ...h.expand((v) => v)];
      if (m['v'] != 1 ||
          h.length != 4 ||
          h.any((v) => v.isEmpty) ||
          discarded.isEmpty ||
          all.length != 108 ||
          all.toSet().length != 108 ||
          all.any((v) => v < 0 || v >= 108) ||
          t < 0 ||
          t >= 4 ||
          ![-1, 1].contains(dir) ||
          a < 0 ||
          a >= 4 ||
          n < 0 ||
          ![1, 2, 4].contains(hum) ||
          (p != null && (!h[t].contains(p) || rank(p) < 13 || hidden))) {
        return false;
      }
      deck = d;
      discard = discarded;
      hands = h;
      turn = t;
      direction = dir;
      active = a;
      moves = n;
      humans = hum;
      pendingWild = p;
      calledLast = called;
      handoff = hidden;
      page = 0;
      winner = -1;
      finished = false;
      won = false;
      score = 0;
      stage = 1;
      note = 'Resume game';
      return true;
    } catch (_) {
      return false;
    }
  }
}
