import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'standard_deck.dart';

/// Classic suit/rank shedding. One human vs three CPUs; draw-one-and-pass
/// variant. Eights choose the next suit; no Color Clash action cards.
class CrazyEightsEngine extends ArcadeEngine {
  CrazyEightsEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<int> stock = [], discard = [];
  List<List<int>> hands = [];
  int activeSuit = 0,
      turn = 0,
      moves = 0,
      page = 0,
      winner = -1,
      noDrawPasses = 0;
  int? pendingEight;
  String note = 'Match suit or rank';
  @override
  String get id => 'crazy_eights';
  @override
  String get title => 'Crazy Eights';
  @override
  String get instruction =>
      'Match the top card by suit or rank. Eights are wild: pick a suit. If you cannot or do not want to play, draw one and pass. Empty your hand first.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFF67E8F9);
  @override
  String get status => pendingEight != null
      ? 'Choose a suit'
      : '${StandardDeck.suits[activeSuit]} • $note';
  @override
  String? get resultTitle => winner == 0
      ? 'VICTORY'
      : winner < 0
      ? 'DRAW'
      : 'CPU WINS';
  @override
  bool? get recordedWin => winner < 0 ? null : won;
  @override
  List<(String, String)> get resultStats => [('Turns', '$moves')];
  @override
  List<String> get controls => turn != 0
      ? ['Continue']
      : pendingEight != null
      ? [...StandardDeck.suits, 'Cancel']
      : [
          'Draw & pass',
          if (page > 0) 'Previous cards',
          if ((page + 1) * 10 < hands[0].length) 'Next cards',
        ];
  @override
  void reset() {
    stock = StandardDeck.shuffled(random);
    hands = List.generate(4, (_) => []);
    discard = [];
    for (var i = 0; i < 5; i++) {
      for (final h in hands) {
        h.add(stock.removeLast());
      }
    }
    for (final h in hands) {
      StandardDeck.sort(h);
    }
    final pos = stock.indexWhere((c) => StandardDeck.rank(c) != 8);
    discard.add(stock.removeAt(pos));
    activeSuit = StandardDeck.suit(discard.last);
    turn = 0;
    moves = 0;
    page = 0;
    pendingEight = null;
    winner = -1;
    noDrawPasses = 0;
    note = 'Match suit or rank';
    finished = false;
    won = false;
    score = 0;
    stage = 1;
  }

  bool legalCard(int p, int card) =>
      hands[p].contains(card) &&
      (StandardDeck.rank(card) == 8 ||
          StandardDeck.suit(card) == activeSuit ||
          StandardDeck.rank(card) == StandardDeck.rank(discard.last));
  bool _play(int card, {int? suit}) {
    if (finished || !legalCard(turn, card)) {
      return false;
    }
    final wild = StandardDeck.rank(card) == 8;
    if (wild && (suit == null || suit < 0 || suit > 3)) {
      pendingEight = card;
      return true;
    }
    hands[turn].remove(card);
    discard.add(card);
    activeSuit = wild ? suit! : StandardDeck.suit(card);
    moves++;
    noDrawPasses = 0;
    pendingEight = null;
    note = 'P${turn + 1}: ${StandardDeck.rankName(card)}';
    if (hands[turn].isEmpty) {
      finished = true;
      winner = turn;
      won = winner == 0;
      score = won ? 1000 : math.max(0, 300 - hands[0].length * 10);
      return true;
    }
    turn = (turn + 1) % 4;
    page = math.min(page, math.max(0, (hands[0].length - 1) ~/ 10));
    return true;
  }

  void _drawPass() {
    if (finished || pendingEight != null) {
      return;
    }
    if (stock.isEmpty && discard.length > 1) {
      final top = discard.removeLast();
      stock = discard..shuffle(random);
      discard = [top];
    }
    if (stock.isNotEmpty) {
      hands[turn].add(stock.removeLast());
      StandardDeck.sort(hands[turn]);
      noDrawPasses = 0;
      note = 'P${turn + 1} drew';
    } else {
      noDrawPasses++;
      note = 'Deck empty: pass';
    }
    moves++;
    if (noDrawPasses >= 4) {
      finished = true;
      winner = -1;
      score = 200;
      return;
    }
    turn = (turn + 1) % 4;
  }

  void _computer() {
    var guard = 0;
    while (!finished && turn != 0 && guard++ < 12) {
      final legal = hands[turn].where((c) => legalCard(turn, c)).toList();
      if (legal.isEmpty) {
        _drawPass();
        continue;
      }
      final card = legal.firstWhere(
        (c) => StandardDeck.rank(c) != 8,
        orElse: () => legal.first,
      );
      final counts = [
        for (var s = 0; s < 4; s++)
          hands[turn].where((c) => StandardDeck.suit(c) == s).length,
      ];
      _play(card, suit: counts.indexOf(counts.reduce(math.max)));
    }
  }

  bool playCard(int card, {int? suit}) {
    if (turn != 0 || finished) {
      return false;
    }
    final ok = _play(card, suit: suit);
    if (ok && pendingEight == null) {
      _computer();
    }
    return ok;
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (turn != 0) {
      _computer();
      return;
    }
    if (pendingEight != null) {
      if (label == 'Cancel') {
        pendingEight = null;
      } else {
        final i = StandardDeck.suits.indexOf(label);
        if (i >= 0) {
          playCard(pendingEight!, suit: i);
        }
      }
      return;
    }
    if (label == 'Draw & pass') {
      _drawPass();
      _computer();
    } else if (label == 'Previous cards' && page > 0) {
      page--;
    } else if (label == 'Next cards' && (page + 1) * 10 < hands[0].length) {
      page++;
    }
  }

  List<int> get visible => hands[0].skip(page * 10).take(10).toList();
  @override
  void tap(Offset p) {
    if (turn != 0 || pendingEight != null) {
      return;
    }
    final cards = visible;
    for (var i = 0; i < cards.length; i++) {
      if (StandardDeck.handRect(i).contains(p)) {
        playCard(cards[i]);
        return;
      }
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var i = 0; i < visible.length; i++)
      BoardTarget(
        StandardDeck.handRect(i),
        '${StandardDeck.name(visible[i])}, ${legalCard(0, visible[i]) ? 'playable' : 'not playable'}',
      ),
  ];
  @override
  void paint(Canvas c) {
    for (var p = 0; p < 4; p++) {
      final r = Rect.fromLTWH(2 + 24.4 * p, 2, 22.5, 10);
      PixelArt.tile(
        c,
        r,
        p == turn ? const Color(0xFF426B78) : const Color(0xFF35435D),
      );
      PixelArt.label(c, 'P${p + 1} ${hands[p].length}', r.center, size: 3.5);
    }
    StandardDeck.draw(c, const Rect.fromLTWH(39, 17, 22, 29), discard.last);
    StandardDeck.draw(c, const Rect.fromLTWH(10, 20, 17, 25), null);
    PixelArt.label(c, '${stock.length}', const Offset(18.5, 49), size: 3.6);
    PixelArt.label(
      c,
      StandardDeck.symbols[activeSuit],
      const Offset(82, 30),
      size: 13,
      color: accent,
    );
    final cards = visible;
    for (var i = 0; i < cards.length; i++) {
      StandardDeck.draw(
        c,
        StandardDeck.handRect(i),
        cards[i],
        enabled: legalCard(0, cards[i]),
      );
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'stock': stock,
    'discard': discard,
    'hands': hands,
    'suit': activeSuit,
    'turn': turn,
    'moves': moves,
    'eight': pendingEight,
    'passes': noDrawPasses,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final s = List<int>.from(m['stock']),
          d = List<int>.from(m['discard']),
          h = (m['hands'] as List).map((v) => List<int>.from(v)).toList();
      final suit = m['suit'] as int,
          t = m['turn'] as int,
          n = m['moves'] as int,
          e = m['eight'] as int?,
          p = m['passes'] as int;
      if (m['v'] != 1 ||
          h.length != 4 ||
          h.any((p) => p.isEmpty) ||
          d.isEmpty ||
          !StandardDeck.completeDeck([...s, ...d, ...h.expand((v) => v)]) ||
          suit < 0 ||
          suit > 3 ||
          t < 0 ||
          t > 3 ||
          n < 0 ||
          p < 0 ||
          p >= 4 ||
          (e != null &&
              (t != 0 || !h[0].contains(e) || StandardDeck.rank(e) != 8))) {
        return false;
      }
      stock = s;
      discard = d;
      hands = h;
      activeSuit = suit;
      turn = t;
      moves = n;
      pendingEight = e;
      noDrawPasses = p;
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
