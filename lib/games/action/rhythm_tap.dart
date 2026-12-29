import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

class RhythmNote {
  RhythmNote(this.lane, this.time, {this.judgment = 0});
  final int lane;
  final double time;
  int judgment; // 0 pending, 1 perfect, 2 good, 3 miss
}

/// Original, procedurally generated beat charts; metronome/hit cues use the
/// project's existing original local pad sounds, no song download required.
class RhythmTapEngine extends ArcadeEngine {
  RhythmTapEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<RhythmNote> notes = [];
  int difficulty = 1,
      perfect = 0,
      good = 0,
      misses = 0,
      combo = 0,
      bestCombo = 0;
  double elapsed = 0, nextBeat = 1.6;
  int? _tone;
  String last = 'Get ready';
  bool playing = false;
  static const colors = [
    Color(0xFF67E8F9),
    Color(0xFFF472B6),
    Color(0xFFFFCB59),
    Color(0xFF86EFAC),
  ];
  double get beat => 60 / [96, 120, 144][difficulty];
  double get window => difficulty == 2 ? 0.18 : .25;
  @override
  String get id => 'rhythm_tap';
  @override
  String get title => 'Rhythm Tap';
  @override
  String get environment => 'city';
  @override
  Color get accent => colors[0];
  @override
  String get instruction =>
      'Tap the matching lane as its note reaches the hit line. Listen to the beat or follow the visual timing. Perfect hits build your combo. Three speeds, original generated charts, no internet.';
  @override
  bool get realtime => true;
  @override
  List<String> get controls => playing
      ? ['1', '2', '3', '4']
      : [
          'Start rhythm',
          'Tempo: ${[96, 120, 144][difficulty]}',
        ];
  @override
  String get status =>
      '$last • Combo $combo • ${[96, 120, 144][difficulty]} BPM';
  @override
  List<(String, String)> get resultStats => [
    ('Perfect', '$perfect'),
    ('Good', '$good'),
    ('Miss', '$misses'),
    ('Best combo', '$bestCombo'),
  ];
  @override
  void reset() {
    playing = false;
    elapsed = 0;
    nextBeat = 1.6;
    perfect = 0;
    good = 0;
    misses = 0;
    combo = 0;
    bestCombo = 0;
    score = 0;
    stage = difficulty + 1;
    last = 'Get ready';
    _tone = null;
    finished = false;
    won = false;
    notes = [];
    var previous = -1;
    for (var i = 0; i < 32; i++) {
      var lane = random.nextInt(4);
      if (lane == previous && random.nextBool()) {
        lane = (lane + 1) % 4;
      }
      previous = lane;
      notes.add(RhythmNote(lane, 1.6 + i * beat));
      if (difficulty > 0 && i % 4 == 3 && i < 31) {
        notes.add(
          RhythmNote((lane + 1 + random.nextInt(3)) % 4, 1.6 + (i + .5) * beat),
        );
      }
    }
  }

  void _miss(RhythmNote n) {
    if (n.judgment != 0) {
      return;
    }
    n.judgment = 3;
    misses++;
    combo = 0;
    last = 'Miss';
  }

  void _finishCheck() {
    if (notes.every((n) => n.judgment != 0) &&
        elapsed >= notes.last.time + window) {
      finished = true;
      won = (perfect + good) / notes.length >= .6;
    }
  }

  bool hitLane(int lane) {
    if (finished || !playing || lane < 0 || lane > 3) {
      return false;
    }
    final pending =
        notes
            .where(
              (n) =>
                  n.lane == lane &&
                  n.judgment == 0 &&
                  (elapsed - n.time).abs() <= window,
            )
            .toList()
          ..sort(
            (a, b) =>
                (elapsed - a.time).abs().compareTo((elapsed - b.time).abs()),
          );
    if (pending.isEmpty) {
      if (elapsed > 1.2) {
        combo = 0;
        last = 'Off beat';
      }
      return false;
    }
    final n = pending.first;
    final accurate = (elapsed - n.time).abs() <= .09;
    n.judgment = accurate ? 1 : 2;
    if (accurate) {
      perfect++;
    } else {
      good++;
    }
    combo++;
    bestCombo = math.max(combo, bestCombo);
    score += (accurate ? 100 : 60) + math.min(combo, 20) * 2;
    last = accurate ? 'Perfect' : 'Good';
    _tone = lane;
    _finishCheck();
    return true;
  }

  @override
  int? takeTone() {
    final t = _tone;
    _tone = null;
    return t;
  }

  @override
  void tap(Offset p) {
    if (!playing) {
      startRhythm();
      return;
    }
    if (p.dx >= 0 && p.dx < 100) {
      hitLane((p.dx / 25).floor());
    }
  }

  void startRhythm() {
    if (!finished) {
      playing = true;
      last = 'Get ready';
    }
  }

  @override
  void command(String label) {
    if (label == 'Start rhythm') {
      startRhythm();
      return;
    }
    if (label.startsWith('Tempo:') && !playing) {
      difficulty = (difficulty + 1) % 3;
      reset();
      return;
    }
    final lane = int.tryParse(label);
    if (lane != null) {
      hitLane(lane - 1);
    }
  }

  @override
  void tick(double seconds) {
    if (finished || !playing || seconds <= 0 || !seconds.isFinite) {
      return;
    }
    elapsed += seconds;
    if (elapsed >= nextBeat) {
      _tone = 0;
      while (nextBeat <= elapsed) {
        nextBeat += beat;
      }
    }
    for (final n in notes) {
      if (n.judgment == 0 && elapsed - n.time > window) {
        _miss(n);
      }
    }
    _finishCheck();
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var lane = 0; lane < 4; lane++)
      BoardTarget(
        Rect.fromLTWH(lane * 25.0, 0, 25, 100),
        'Tap lane ${lane + 1}',
      ),
  ];
  @override
  void paint(Canvas c) {
    for (var i = 0; i < 4; i++) {
      final r = Rect.fromLTWH(i * 25.0, 0, 25, 100).deflate(.6);
      PixelArt.rect(c, r, const Color(0xFF1D2844));
      PixelArt.rect(
        c,
        Rect.fromLTWH(r.left, 83, r.width, 16),
        colors[i].withValues(alpha: .3),
      );
      PixelArt.label(
        c,
        '${i + 1}',
        Offset(r.center.dx, 92),
        size: 9,
        color: colors[i],
      );
    }
    PixelArt.rect(c, const Rect.fromLTWH(0, 79, 100, 2), Colors.white);
    final speed = 60 / beat;
    for (final n in notes) {
      if (n.judgment != 0) {
        continue;
      }
      final y = 80 - (n.time - elapsed) * speed;
      if (y < -5 || y > 95) {
        continue;
      }
      PixelArt.tile(
        c,
        Rect.fromCenter(
          center: Offset((n.lane + .5) * 25, y),
          width: 19,
          height: 6,
        ),
        colors[n.lane],
      );
    }
    PixelArt.label(c, last, const Offset(50, 11), size: 6, color: Colors.white);
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'playing': playing,
    'difficulty': difficulty,
    'elapsed': elapsed,
    'nextBeat': nextBeat,
    'score': score,
    'perfect': perfect,
    'good': good,
    'misses': misses,
    'combo': combo,
    'best': bestCombo,
    'notes': [
      for (final n in notes) [n.lane, n.time, n.judgment],
    ],
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final d = m['difficulty'] as int, started = m['playing'] as bool;
      final e = (m['elapsed'] as num).toDouble(),
          beatAt = (m['nextBeat'] as num).toDouble();
      final s = m['score'] as int,
          p = m['perfect'] as int,
          g = m['good'] as int,
          miss = m['misses'] as int,
          c = m['combo'] as int,
          b = m['best'] as int;
      final ns = <RhythmNote>[];
      for (final a in m['notes'] as List) {
        final lane = a[0] as int,
            time = (a[1] as num).toDouble(),
            j = a[2] as int;
        if (lane < 0 ||
            lane > 3 ||
            !time.isFinite ||
            time < 1 ||
            j < 0 ||
            j > 3 ||
            (ns.isNotEmpty && time <= ns.last.time)) {
          return false;
        }
        ns.add(RhythmNote(lane, time, judgment: j));
      }
      if (m['v'] != 1 ||
          d < 0 ||
          d > 2 ||
          !e.isFinite ||
          e < 0 ||
          !beatAt.isFinite ||
          beatAt < e ||
          ns.length < 32 ||
          ns.length > 40 ||
          [s, p, g, miss, c, b].any((x) => x < 0) ||
          p != ns.where((n) => n.judgment == 1).length ||
          g != ns.where((n) => n.judgment == 2).length ||
          miss != ns.where((n) => n.judgment == 3).length ||
          c > b) {
        return false;
      }
      difficulty = d;
      playing = started;
      elapsed = e;
      nextBeat = beatAt;
      score = s;
      perfect = p;
      good = g;
      misses = miss;
      combo = c;
      bestCombo = b;
      notes = ns;
      last = 'Resume';
      _tone = null;
      stage = d + 1;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
