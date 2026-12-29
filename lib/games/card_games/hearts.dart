import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'standard_deck.dart';

/// Four-seat Hearts; one human and three computer opponents. Standard passing,
/// follow-suit, first-trick restrictions, breaking hearts and shoot-the-moon.
class HeartsEngine extends ArcadeEngine {
  HeartsEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<List<int>> hands = [], captured = [];
  List<(int, int)> trick = [], lastTrick = [];
  List<int> totals = [0, 0, 0, 0];
  final Set<int> passing = {};
  int turn = 0, hand = 1, tricks = 0, page = 0, winningSeat = -1;
  bool broken = false;
  String phase = 'pass';
  String note = '';
  int get passOffset => const [1, 3, 2, 0][(hand - 1) % 4];
  String get passDirection =>
      const ['hold', 'left', 'across', 'right'][passOffset];
  @override
  String get id => 'hearts';
  @override
  String get title => 'Hearts';
  @override
  String get instruction =>
      'Avoid hearts (1 point each) and the queen of spades (13). Follow the lead suit, start with 2♣, and do not lead hearts until broken. Pass three cards between hands. Lowest score wins when someone reaches 100.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFF472B6);
  @override
  String get status => switch (phase) {
    'pass' => 'Pass 3 $passDirection • ${passing.length}/3',
    'between' => 'P${turn + 1} took the trick • $note',
    'handOver' => 'Hand $hand complete • You ${totals[0]} points',
    _ => 'Trick ${tricks + 1}/13 • ${broken ? 'Hearts open' : 'Hearts closed'}',
  };
  @override
  String? get resultTitle => winningSeat == 0
      ? 'VICTORY'
      : winningSeat < 0
      ? 'DRAW'
      : 'CPU WINS';
  @override
  bool? get recordedWin => winningSeat < 0 ? null : won;
  @override
  List<(String, String)> get resultStats => [
    for (var p = 0; p < 4; p++) ('P${p + 1}', '${totals[p]}'),
  ];
  @override
  List<String> get controls => phase == 'between'
      ? ['Next trick']
      : phase == 'handOver'
      ? ['Next hand']
      : [
          if (phase == 'pass' && passing.length == 3) 'Pass 3 cards',
          if (page > 0) 'Previous cards',
          if ((page + 1) * 10 < hands[0].length) 'Next cards',
        ];
  @override
  void reset() {
    totals = [0, 0, 0, 0];
    hand = 1;
    winningSeat = -1;
    score = 0;
    stage = 1;
    finished = false;
    won = false;
    _deal();
  }

  void _deal() {
    final deck = StandardDeck.shuffled(random);
    hands = [for (var p = 0; p < 4; p++) deck.sublist(p * 13, (p + 1) * 13)];
    for (final h in hands) {
      StandardDeck.sort(h);
    }
    captured = List.generate(4, (_) => []);
    trick = [];
    lastTrick = [];
    passing.clear();
    tricks = 0;
    page = 0;
    broken = false;
    phase = passOffset == 0 ? 'play' : 'pass';
    note = '';
    if (phase == 'play') {
      _startPlay();
    }
  }

  void togglePass(int card) {
    if (phase != 'pass' || !hands[0].contains(card)) {
      return;
    }
    if (passing.remove(card)) {
      return;
    }
    if (passing.length < 3) {
      passing.add(card);
    }
  }

  List<int> _cpuPass(List<int> hand) {
    final sorted = [...hand]
      ..sort((a, b) {
        int weight(int c) => c == StandardDeck.queenSpades
            ? 100
            : StandardDeck.suit(c) == 3 && StandardDeck.highRank(c) >= 13
            ? 70
            : StandardDeck.highRank(c) * 3 + StandardDeck.points(c) * 2;
        return weight(b).compareTo(weight(a));
      });
    return sorted.take(3).toList();
  }

  bool passCards() {
    if (phase != 'pass' || passing.length != 3) {
      return false;
    }
    final chosen = [
      passing.toList(),
      for (var p = 1; p < 4; p++) _cpuPass(hands[p]),
    ];
    for (var p = 0; p < 4; p++) {
      hands[p].removeWhere(chosen[p].contains);
    }
    for (var p = 0; p < 4; p++) {
      hands[(p + passOffset) % 4].addAll(chosen[p]);
    }
    for (final h in hands) {
      StandardDeck.sort(h);
    }
    passing.clear();
    _startPlay();
    return true;
  }

  void _startPlay() {
    phase = 'play';
    turn = hands.indexWhere((h) => h.contains(StandardDeck.twoClubs));
    page = 0;
    _computer();
  }

  List<int> legalCards(int p) {
    final h = hands[p];
    if (h.isEmpty) {
      return [];
    }
    if (trick.isEmpty) {
      if (tricks == 0 && h.contains(StandardDeck.twoClubs)) {
        return [StandardDeck.twoClubs];
      }
      if (!broken) {
        final nonHeart = h.where((c) => StandardDeck.suit(c) != 2).toList();
        if (nonHeart.isNotEmpty) {
          return nonHeart;
        }
      }
      return [...h];
    }
    final lead = StandardDeck.suit(trick.first.$2),
        follow = h.where((c) => StandardDeck.suit(c) == lead).toList();
    if (follow.isNotEmpty) {
      return follow;
    }
    if (tricks == 0) {
      final safe = h.where((c) => StandardDeck.points(c) == 0).toList();
      if (safe.isNotEmpty) {
        return safe;
      }
    }
    return [...h];
  }

  static int trickWinner(List<(int, int)> trick) {
    final lead = StandardDeck.suit(trick.first.$2);
    var winner = trick.first;
    for (final play in trick) {
      if (StandardDeck.suit(play.$2) == lead &&
          StandardDeck.highRank(play.$2) > StandardDeck.highRank(winner.$2)) {
        winner = play;
      }
    }
    return winner.$1;
  }

  static List<int> handPoints(List<List<int>> captured) {
    final points = [
      for (final pile in captured)
        pile.fold<int>(0, (sum, c) => sum + StandardDeck.points(c)),
    ];
    final moon = points.indexOf(26);
    return moon < 0 ? points : [for (var p = 0; p < 4; p++) p == moon ? 0 : 26];
  }

  bool _play(int card) {
    if (phase != 'play' || !legalCards(turn).contains(card)) {
      return false;
    }
    hands[turn].remove(card);
    trick.add((turn, card));
    if (StandardDeck.suit(card) == 2) {
      broken = true;
    }
    if (trick.length == 4) {
      turn = trickWinner(trick);
      lastTrick = [...trick];
      captured[turn].addAll(trick.map((e) => e.$2));
      note =
          '${trick.fold<int>(0, (n, p) => n + StandardDeck.points(p.$2))} points';
      trick = [];
      tricks++;
      if (tricks == 13) {
        final pts = handPoints(captured);
        for (var i = 0; i < 4; i++) {
          totals[i] += pts[i];
        }
        phase = 'handOver';
        if (totals.any((v) => v >= 100)) {
          final low = totals.reduce(math.min);
          final best = [
            for (var p = 0; p < 4; p++)
              if (totals[p] == low) p,
          ];
          winningSeat = best.length == 1 ? best.single : -1;
          finished = true;
          won = winningSeat == 0;
          score = won
              ? math.max(300, 1500 - totals[0] * 5)
              : winningSeat == -1
              ? 450
              : math.max(0, 400 - totals[0] * 2);
        }
      } else {
        phase = 'between';
      }
      page = 0;
    } else {
      turn = (turn + 1) % 4;
    }
    return true;
  }

  int _choose(int p) {
    final legal = legalCards(p);
    if (legal.length == 1) {
      return legal.single;
    }
    if (trick.isEmpty) {
      return legal.reduce(
        (a, b) => StandardDeck.highRank(a) <= StandardDeck.highRank(b) ? a : b,
      );
    }
    final lead = StandardDeck.suit(trick.first.$2);
    if (legal.every((c) => StandardDeck.suit(c) != lead)) {
      return legal.reduce((a, b) {
        int risk(int c) =>
            StandardDeck.points(c) * 100 + StandardDeck.highRank(c);
        return risk(a) >= risk(b) ? a : b;
      });
    }
    final highest = trick
        .where((p) => StandardDeck.suit(p.$2) == lead)
        .map((p) => StandardDeck.highRank(p.$2))
        .reduce(math.max);
    final under = legal
        .where((c) => StandardDeck.highRank(c) < highest)
        .toList();
    if (under.isNotEmpty) {
      return under.reduce(
        (a, b) => StandardDeck.highRank(a) >= StandardDeck.highRank(b) ? a : b,
      );
    }
    return legal.reduce(
      (a, b) => StandardDeck.highRank(a) <= StandardDeck.highRank(b) ? a : b,
    );
  }

  void _computer() {
    while (!finished && phase == 'play' && turn != 0) {
      if (!_play(_choose(turn))) {
        break;
      }
    }
  }

  bool playCard(int card) {
    if (turn != 0 || phase != 'play' || finished) {
      return false;
    }
    final ok = _play(card);
    if (ok) {
      page = math.min(page, math.max(0, (hands[0].length - 1) ~/ 10));
      _computer();
    }
    return ok;
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label == 'Pass 3 cards') {
      passCards();
    } else if (label == 'Next trick' && phase == 'between') {
      phase = 'play';
      lastTrick = [];
      _computer();
    } else if (label == 'Next hand' && phase == 'handOver') {
      hand++;
      stage = hand;
      _deal();
    } else if (label == 'Previous cards' && page > 0) {
      page--;
    } else if (label == 'Next cards' && (page + 1) * 10 < hands[0].length) {
      page++;
    }
  }

  List<int> get visible => hands[0].skip(page * 10).take(10).toList();
  @override
  void tap(Offset p) {
    final cards = visible;
    for (var i = 0; i < cards.length; i++) {
      if (StandardDeck.handRect(i).contains(p)) {
        if (phase == 'pass') {
          togglePass(cards[i]);
        } else {
          playCard(cards[i]);
        }
        return;
      }
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var i = 0; i < visible.length; i++)
      BoardTarget(
        StandardDeck.handRect(i),
        '${StandardDeck.name(visible[i])}${phase == 'play' && !legalCards(0).contains(visible[i]) ? ', not playable' : ''}',
        selected: passing.contains(visible[i]),
      ),
  ];
  @override
  void paint(Canvas c) {
    for (var p = 0; p < 4; p++) {
      final r = Rect.fromLTWH(2 + p * 24.4, 2, 22.5, 9);
      PixelArt.tile(
        c,
        r,
        p == turn ? const Color(0xFF78527A) : const Color(0xFF35435D),
      );
      PixelArt.label(c, 'P${p + 1}: ${totals[p]}', r.center, size: 3.6);
    }
    final shown = lastTrick.isNotEmpty ? lastTrick : trick;
    if (phase == 'pass') {
      PixelArt.label(
        c,
        'SELECT THREE',
        const Offset(50, 33),
        size: 6,
        color: accent,
      );
    } else {
      for (final (p, card) in shown) {
        final r = Rect.fromLTWH(7 + p * 22, 18, 17, 27);
        StandardDeck.draw(c, r, card);
        PixelArt.label(c, 'P${p + 1}', Offset(r.center.dx, 49), size: 3.2);
      }
    }
    final cards = visible;
    for (var i = 0; i < cards.length; i++) {
      StandardDeck.draw(
        c,
        StandardDeck.handRect(i),
        cards[i],
        selected: passing.contains(cards[i]),
        enabled: phase != 'play' || legalCards(0).contains(cards[i]),
      );
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'hands': hands,
    'captured': captured,
    'trick': [
      for (final (p, c) in trick) [p, c],
    ],
    'last': [
      for (final (p, c) in lastTrick) [p, c],
    ],
    'totals': totals,
    'passing': passing.toList(),
    'turn': turn,
    'hand': hand,
    'tricks': tricks,
    'broken': broken,
    'phase': phase,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final h = (m['hands'] as List).map((v) => List<int>.from(v)).toList(),
          cap = (m['captured'] as List).map((v) => List<int>.from(v)).toList();
      List<(int, int)> pairs(dynamic raw) => (raw as List).map((v) {
        final a = List<int>.from(v);
        if (a.length != 2 || a[0] < 0 || a[0] > 3 || a[1] < 0 || a[1] > 51) {
          throw const FormatException();
        }
        return (a[0], a[1]);
      }).toList();
      final t = pairs(m['trick']),
          last = pairs(m['last']),
          points = List<int>.from(m['totals']),
          picks = List<int>.from(m['passing']);
      final player = m['turn'] as int,
          round = m['hand'] as int,
          count = m['tricks'] as int,
          open = m['broken'] as bool,
          ph = m['phase'] as String;
      if (m['v'] != 1 ||
          h.length != 4 ||
          cap.length != 4 ||
          points.length != 4 ||
          points.any((v) => v < 0 || v >= 100) ||
          player < 0 ||
          player > 3 ||
          round < 1 ||
          count < 0 ||
          count > 13 ||
          !['pass', 'play', 'between', 'handOver'].contains(ph) ||
          t.length > 3 ||
          last.length > 4 ||
          picks.length > 3 ||
          picks.toSet().length != picks.length ||
          !picks.every(h[0].contains) ||
          !StandardDeck.completeDeck([
            ...h.expand((p) => p),
            ...cap.expand((p) => p),
            ...t.map((p) => p.$2),
          ]) ||
          cap.expand((p) => p).length != count * 4 ||
          last.any((p) => !cap.any((pile) => pile.contains(p.$2))) ||
          (ph == 'play' && player != 0) ||
          (ph == 'pass' && h.any((p) => p.length != 13)) ||
          (ph == 'handOver' && count != 13) ||
          (ph == 'between' && count >= 13)) {
        return false;
      }
      hands = h;
      captured = cap;
      trick = t;
      lastTrick = last;
      totals = points;
      passing
        ..clear()
        ..addAll(picks);
      turn = player;
      hand = round;
      tricks = count;
      broken = open;
      phase = ph;
      page = 0;
      note = 'Resumed';
      winningSeat = -1;
      finished = false;
      won = false;
      score = 0;
      stage = hand;
      return true;
    } catch (_) {
      return false;
    }
  }
}
