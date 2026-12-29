import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/action_sprites.dart';

class PlatformerEngine extends ArcadeEngine {
  PlatformerEngine();
  static const worldWidth = 250.0,
      groundY = 82.0,
      playerWidth = 7.0,
      playerHeight = 10.0;
  int lives = 3, level = 1, coins = 0, held = 0;
  double x = 8, bottom = 82, vy = 0, walkPulse = 0;
  bool grounded = true;
  final Set<int> collected = {};
  List<Rect> platforms = [];
  List<Offset> gems = [];
  @override
  String get id => 'platformer';
  @override
  String get title => 'Platformer';
  @override
  String get instruction =>
      'Hold Left or Right to move, and tap Jump to cross gaps. Collect gems and reach the flag through three levels. You have three lives.';
  @override
  String get environment => 'jungle';
  @override
  Color get accent => const Color(0xFFFFCB59);
  @override
  bool get realtime => true;
  @override
  List<String> get controls => ['Left', 'Jump', 'Right'];
  @override
  List<String> get holdControls => const ['Left', 'Right'];
  @override
  String get status => 'Level $level/3 • Lives $lives • Gems $coins';
  @override
  List<(String, String)> get resultStats => [
    ('Level', '$level'),
    ('Gems', '$coins'),
    ('Lives', '$lives'),
  ];
  Rect get player =>
      Rect.fromLTWH(x, bottom - playerHeight, playerWidth, playerHeight);
  double get camera => (x - 26).clamp(0.0, worldWidth - 100).toDouble();
  void _level() {
    final gaps = level == 1
        ? [(55.0, 70.0), (125.0, 143.0), (185.0, 201.0)]
        : level == 2
        ? [(43.0, 60.0), (98.0, 117.0), (165.0, 185.0)]
        : [(35.0, 55.0), (95.0, 115.0), (145.0, 168.0), (198.0, 216.0)];
    final ledges = <Rect>[];
    var start = 0.0;
    for (final (a, b) in gaps) {
      ledges.add(Rect.fromLTWH(start, groundY, a - start, 18));
      start = b;
    }
    ledges.add(Rect.fromLTWH(start, groundY, worldWidth - start, 18));
    if (level == 1) {
      ledges.addAll([
        const Rect.fromLTWH(76, 68, 22, 4),
        const Rect.fromLTWH(148, 68, 21, 4),
        const Rect.fromLTWH(207, 68, 21, 4),
      ]);
    }
    if (level == 2) {
      ledges.addAll([
        const Rect.fromLTWH(65, 68, 25, 4),
        const Rect.fromLTWH(122, 68, 25, 4),
        const Rect.fromLTWH(190, 68, 23, 4),
      ]);
    }
    if (level == 3) {
      ledges.addAll([
        const Rect.fromLTWH(59, 68, 22, 4),
        const Rect.fromLTWH(119, 68, 20, 4),
        const Rect.fromLTWH(172, 68, 18, 4),
        const Rect.fromLTWH(219, 68, 22, 4),
      ]);
    }
    platforms = ledges;
    gems = [
      for (final p in platforms)
        if (p.width >= 15) Offset(p.center.dx, p.top - 7),
    ];
    collected.clear();
    _respawn();
  }

  void _respawn() {
    x = 8;
    bottom = 82;
    vy = 0;
    held = 0;
    walkPulse = 0;
    grounded = true;
  }

  @override
  void reset() {
    lives = 3;
    level = 1;
    coins = 0;
    score = 0;
    stage = 1;
    finished = false;
    won = false;
    _level();
  }

  void jump() {
    if (grounded && !finished) {
      vy = -73;
      grounded = false;
    }
  }

  @override
  void command(String label) {
    if (label == 'Jump') {
      jump();
    } else if (label == 'Left' || label == 'Right') {
      held = label == 'Left' ? -1 : 1;
      walkPulse = .15;
    }
  }

  @override
  void commandDown(String label) {
    if (label == 'Left' || label == 'Right') {
      held = label == 'Left' ? -1 : 1;
      walkPulse = 0;
    } else {
      command(label);
    }
  }

  @override
  void commandUp(String label) {
    if ((held < 0 && label == 'Left') || (held > 0 && label == 'Right')) {
      held = 0;
      walkPulse = 0;
    }
  }

  @override
  void cancelDrag() {
    held = 0;
    walkPulse = 0;
  }

  @override
  void tap(Offset p) => jump();
  void _step(double dt) {
    if (walkPulse > 0) {
      walkPulse -= dt;
      if (walkPulse <= 0) {
        held = 0;
      }
    }
    x = (x + held * 41 * dt).clamp(0.0, worldWidth - playerWidth).toDouble();
    final oldBottom = bottom;
    vy += 145 * dt;
    bottom += vy * dt;
    grounded = false;
    if (vy >= 0) {
      double? landing;
      for (final p in platforms) {
        if (oldBottom <= p.top + .01 &&
            bottom >= p.top &&
            x + playerWidth > p.left &&
            x < p.right) {
          landing = landing == null ? p.top : math.min(landing, p.top);
        }
      }
      if (landing != null) {
        bottom = landing;
        vy = 0;
        grounded = true;
      }
    }
    for (var i = 0; i < gems.length; i++) {
      if (!collected.contains(i) && player.inflate(1.8).contains(gems[i])) {
        collected.add(i);
        coins++;
        score += 25;
      }
    }
    if (bottom > 115) {
      lives--;
      if (lives <= 0) {
        finished = true;
        won = false;
      } else {
        _respawn();
      }
      return;
    }
    if (x > worldWidth - 15 && bottom >= groundY - 1 && grounded) {
      score += 200;
      if (level >= 3) {
        finished = true;
        won = true;
      } else {
        level++;
        stage = level;
        _level();
      }
    }
  }

  @override
  void tick(double seconds) {
    if (finished || seconds <= 0 || !seconds.isFinite) {
      return;
    }
    final steps = math.max(1, (seconds * 120).ceil());
    for (var i = 0; i < steps && !finished; i++) {
      _step(seconds / steps);
    }
  }

  @override
  void paint(Canvas c) {
    PixelArt.rect(
      c,
      const Rect.fromLTWH(0, 0, 100, 100),
      level == 1
          ? const Color(0xFF26485A)
          : level == 2
          ? const Color(0xFF554256)
          : const Color(0xFF314F45),
    );
    for (var j = 0; j < 7; j++) {
      final tx = j * 17 - (camera * .3) % 17;
      PixelArt.rect(c, Rect.fromLTWH(tx, 52, 12, 36), const Color(0xFF486A65));
    }
    c.save();
    c.translate(-camera, 0);
    for (final p in platforms) {
      PixelArt.tile(c, p, const Color(0xFF805B3D));
      PixelArt.rect(
        c,
        Rect.fromLTWH(p.left, p.top, p.width, 2),
        const Color(0xFF86EFAC),
      );
    }
    for (var i = 0; i < gems.length; i++) {
      if (!collected.contains(i)) {
        paintActionSprite(
          c,
          'gem',
          Rect.fromCenter(center: gems[i], width: 7, height: 7),
          fallback: accent,
        );
      }
    }
    final flag = Rect.fromLTWH(worldWidth - 12, 63, 8, 19);
    PixelArt.rect(
      c,
      Rect.fromLTWH(flag.left, flag.top, 1, flag.height),
      Colors.white,
    );
    PixelArt.rect(c, Rect.fromLTWH(flag.left + 1, flag.top, 7, 6), accent);
    paintActionSprite(
      c,
      grounded && held != 0 && (x / 4).floor().isOdd ? 'runner2' : 'runner1',
      player.inflate(1),
      fallback: accent,
      flip: held < 0,
    );
    c.restore();
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'level': level,
    'lives': lives,
    'coins': coins,
    'score': score,
    'x': x,
    'bottom': bottom,
    'vy': vy,
    'grounded': grounded,
    'collected': collected.toList(),
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final l = m['level'] as int,
          life = m['lives'] as int,
          coin = m['coins'] as int,
          points = m['score'] as int;
      final px = (m['x'] as num).toDouble(),
          b = (m['bottom'] as num).toDouble(),
          v = (m['vy'] as num).toDouble();
      final g = m['grounded'] as bool, done = List<int>.from(m['collected']);
      if (m['v'] != 1 ||
          l < 1 ||
          l > 3 ||
          life < 1 ||
          life > 3 ||
          coin < 0 ||
          points < 0 ||
          [px, b, v].any((x) => !x.isFinite) ||
          px < 0 ||
          px > worldWidth - playerWidth ||
          b < 30 ||
          b > 115 ||
          v.abs() > 150 ||
          done.toSet().length != done.length ||
          done.any((i) => i < 0 || i >= (l == 3 ? 9 : 7))) {
        return false;
      }
      level = l;
      lives = life;
      coins = coin;
      score = points;
      stage = l;
      _level();
      collected.addAll(done);
      x = px;
      bottom = b;
      vy = v;
      grounded = g;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
