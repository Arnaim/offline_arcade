import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/adventure_sprites.dart';

class Alien {
  Alien(this.p, this.hp, this.kind);
  Offset p;
  int hp;
  final int kind;
}

class AlienSurvivalEngine extends ArcadeEngine {
  @override
  String get id => 'alien_survival';
  @override
  String get title => 'Alien Survival';
  @override
  String get instruction =>
      'Drag anywhere to move your scout. Energy pulses automatically repel the nearest alien. Collect crystals, upgrade, and survive 75 seconds.';
  @override
  String get environment => 'space';
  @override
  Color get accent => const Color(0xFF86EFAC);
  @override
  bool get realtime => true;
  Offset player = const Offset(50, 50),
      target = const Offset(50, 50),
      beam = Offset.zero;
  final aliens = <Alien>[];
  final crystals = <Offset>[];
  double elapsed = 0,
      spawn = 0.5,
      fire = 0.4,
      flash = 0,
      invulnerable = 0,
      dash = 0,
      dashWait = 0;
  int hp = 5, kills = 0, energy = 0, level = 1, spawnIndex = 0;
  @override
  String get status => finished
      ? (won ? 'Evacuation successful' : 'Scout disabled')
      : '${(75 - elapsed).ceil()}s · Hull $hp · Lv $level · $energy crystals';
  @override
  List<String> get controls => ['Dash', 'Upgrade'];
  @override
  List<(String, String)> get resultStats => [
    ('Aliens repelled', '$kills'),
    ('Upgrade level', '$level'),
    ('Survived', '${elapsed.floor()}s'),
  ];
  @override
  void reset() {
    player = target = const Offset(50, 50);
    beam = Offset.zero;
    aliens.clear();
    crystals.clear();
    elapsed = flash = invulnerable = dash = dashWait = 0;
    spawn = 0.5;
    fire = 0.4;
    hp = 5;
    kills = energy = spawnIndex = score = 0;
    stage = level = 1;
    finished = won = false;
  }

  @override
  void tap(Offset p) {
    if (!finished) {
      target = Offset(
        p.dx.clamp(5.0, 95.0).toDouble(),
        p.dy.clamp(5.0, 95.0).toDouble(),
      );
    }
  }

  @override
  void beginDrag(Offset p) => tap(p);
  @override
  void pointer(Offset p) => tap(p);
  @override
  void drag(Offset from, Offset to) => tap(to);
  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label == 'Dash' && dashWait <= 0) {
      dash = 0.35;
      dashWait = 3;
    }
    if (label == 'Upgrade' && energy >= 5 && level < 5) {
      energy -= 5;
      level++;
      hp = math.min(5, hp + 1);
    }
  }

  void _spawn() {
    final i = spawnIndex++, side = i % 4, along = 8 + (i * 29 % 85).toDouble();
    final p = switch (side) {
      0 => Offset(along, 0),
      1 => Offset(100, along),
      2 => Offset(along, 100),
      _ => Offset(0, along),
    };
    final kind = stage >= 3 && i % 5 == 0
        ? 2
        : i % 3 == 0
        ? 1
        : 0;
    aliens.add(
      Alien(
        p,
        kind == 2
            ? 4
            : kind == 1
            ? 2
            : 1,
        kind,
      ),
    );
  }

  void _pulse() {
    Alien? nearest;
    var dist = 36.0 + level * 2;
    for (final a in aliens) {
      final d = (a.p - player).distance;
      if (d < dist) {
        nearest = a;
        dist = d;
      }
    }
    if (nearest == null) {
      return;
    }
    beam = nearest.p;
    flash = 0.13;
    nearest.hp -= level >= 4 ? 2 : 1;
    if (nearest.hp <= 0) {
      aliens.remove(nearest);
      kills++;
      score += nearest.kind == 2 ? 60 : 25;
      if (crystals.length < 40) {
        crystals.add(nearest.p);
      }
    }
  }

  @override
  void tick(double seconds) {
    if (finished) {
      return;
    }
    var rest = seconds.clamp(0.0, 0.25).toDouble();
    while (rest > 0 && !finished) {
      final dt = math.min(rest, 1 / 60);
      rest -= dt;
      elapsed = math.min(75.0, elapsed + dt);
      stage = math.min(5, elapsed.floor() ~/ 15 + 1);
      flash = math.max(0.0, flash - dt);
      invulnerable = math.max(0.0, invulnerable - dt);
      dash = math.max(0.0, dash - dt);
      dashWait = math.max(0.0, dashWait - dt);
      final movement = target - player, step = dt * (dash > 0 ? 74 : 30);
      if (movement.distance > 0.01) {
        player +=
            movement / movement.distance * math.min(step, movement.distance);
      }
      spawn -= dt;
      if (spawn <= 0 && aliens.length < 38) {
        _spawn();
        spawn = math.max(0.37, 1.15 - stage * 0.12);
      }
      fire -= dt;
      if (fire <= 0) {
        _pulse();
        fire = math.max(0.19, 0.62 - level * 0.075);
      }
      for (var i = aliens.length - 1; i >= 0; i--) {
        final a = aliens[i], d = player - a.p;
        if (d.distance > 0.01) {
          a.p +=
              d /
              d.distance *
              math.min(
                d.distance,
                dt *
                        (a.kind == 2
                            ? 9
                            : a.kind == 1
                            ? 16
                            : 11) +
                    stage * dt,
              );
        }
        if ((a.p - player).distance < 5 && invulnerable == 0 && dash == 0) {
          hp--;
          invulnerable = 1;
          aliens.removeAt(i);
          if (hp <= 0) {
            finished = true;
            won = false;
            break;
          }
        }
      }
      for (var i = crystals.length - 1; i >= 0; i--) {
        if ((crystals[i] - player).distance < 6) {
          crystals.removeAt(i);
          energy++;
          score += 10;
        }
      }
      if (!finished && elapsed >= 75) {
        finished = won = true;
        score += 500 + hp * 100;
      }
    }
  }

  @override
  void paint(Canvas c) {
    PixelArt.backdrop(c, environment);
    for (var i = 0; i < 12; i++) {
      final p = Offset(
        (i * 19 % 94 + 3).toDouble(),
        (i * 31 % 94 + 3).toDouble(),
      );
      c.drawCircle(p, 1.2, Paint()..color = const Color(0xFF344F66));
    }
    for (final crystal in crystals) {
      final path = Path()
        ..moveTo(crystal.dx, crystal.dy - 2.4)
        ..lineTo(crystal.dx + 1.8, crystal.dy)
        ..lineTo(crystal.dx, crystal.dy + 2.4)
        ..lineTo(crystal.dx - 1.8, crystal.dy)
        ..close();
      c.drawPath(path, Paint()..color = accent);
    }
    for (final a in aliens) {
      final size = a.kind == 2 ? 11.0 : 8.0;
      paintAdventureSprite(
        c,
        a.kind == 2 ? 'body' : 'robot',
        Rect.fromCenter(center: a.p, width: size, height: size),
        fallback: Colors.redAccent,
      );
      if (a.hp > 1) {
        PixelArt.rect(
          c,
          Rect.fromCenter(
            center: a.p - Offset(0, size / 2 + 1),
            width: a.hp * 1.4,
            height: 0.75,
          ),
          Colors.redAccent,
        );
      }
    }
    if (flash > 0) {
      c.drawLine(
        player,
        beam,
        Paint()
          ..color = accent
          ..strokeWidth = 1.1,
      );
    }
    if (invulnerable == 0 || (invulnerable * 12).floor().isEven) {
      c.drawCircle(
        player,
        4,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
      final path = Path()
        ..moveTo(player.dx, player.dy - 3.5)
        ..lineTo(player.dx + 3, player.dy + 3)
        ..lineTo(player.dx, player.dy + 1.5)
        ..lineTo(player.dx - 3, player.dy + 3)
        ..close();
      c.drawPath(path, Paint()..color = const Color(0xFF67E8F9));
    }
    for (var i = 0; i < 5; i++) {
      PixelArt.tile(
        c,
        Rect.fromLTWH(3 + i * 4.0, 3, 3.5, 3),
        i < hp ? accent : const Color(0xFF28384B),
      );
    }
    PixelArt.label(
      c,
      dashWait > 0 ? 'DASH ${dashWait.ceil()}s' : 'DASH READY',
      const Offset(76, 4),
      size: 3,
      color: accent,
    );
  }

  @override
  String save() => jsonEncode({
    'p': [player.dx, player.dy],
    't': [target.dx, target.dy],
    'b': [beam.dx, beam.dy],
    'a': aliens.map((a) => [a.p.dx, a.p.dy, a.hp, a.kind]).toList(),
    'c': crystals.map((p) => [p.dx, p.dy]).toList(),
    'e': elapsed,
    'sp': spawn,
    'f': fire,
    'fl': flash,
    'i': invulnerable,
    'd': dash,
    'w': dashWait,
    'hp': hp,
    'k': kills,
    'en': energy,
    'lv': level,
    'si': spawnIndex,
    's': score,
    'done': finished,
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      Offset vec(dynamic v) {
        final l = v as List;
        return Offset((l[0] as num).toDouble(), (l[1] as num).toDouble());
      }

      double n(String k) => (j[k] as num).toDouble();
      final p = vec(j['p']), t = vec(j['t']), b = vec(j['b']);
      final a = (j['a'] as List).map((v) {
            final l = v as List;
            return Alien(vec(l), l[2] as int, l[3] as int);
          }).toList(),
          c = (j['c'] as List).map(vec).toList();
      final e = n('e'),
          sp = n('sp'),
          f = n('f'),
          fl = n('fl'),
          i = n('i'),
          d = n('d'),
          w = n('w');
      final health = j['hp'] as int,
          k = j['k'] as int,
          en = j['en'] as int,
          lv = j['lv'] as int,
          si = j['si'] as int,
          s = j['s'] as int,
          done = j['done'] as bool;
      bool onBoard(Offset o) =>
          o.isFinite && o.dx >= 0 && o.dx <= 100 && o.dy >= 0 && o.dy <= 100;
      if (!onBoard(p) ||
          !onBoard(t) ||
          !onBoard(b) ||
          [e, sp, f, fl, i, d, w].any((v) => !v.isFinite) ||
          e < 0 ||
          e > 75 ||
          health < 0 ||
          health > 5 ||
          lv < 1 ||
          lv > 5 ||
          [k, en, si, s].any((v) => v < 0) ||
          a.length > 38 ||
          c.length > 40 ||
          a.any(
            (v) =>
                !onBoard(v.p) ||
                v.hp < 1 ||
                v.hp > 4 ||
                v.kind < 0 ||
                v.kind > 2,
          ) ||
          c.any((v) => !onBoard(v))) {
        return false;
      }
      player = p;
      target = t;
      beam = b;
      aliens
        ..clear()
        ..addAll(a);
      crystals
        ..clear()
        ..addAll(c);
      elapsed = e;
      spawn = sp;
      fire = f;
      flash = fl;
      invulnerable = i;
      dash = d;
      dashWait = w;
      hp = health;
      kills = k;
      energy = en;
      level = lv;
      spawnIndex = si;
      score = s;
      finished = done;
      won = done && health > 0 && e >= 75;
      stage = math.min(5, e.floor() ~/ 15 + 1);
      return true;
    } catch (_) {
      return false;
    }
  }
}
