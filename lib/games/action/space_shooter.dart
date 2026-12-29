import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/action_sprites.dart';

class SpaceFoe {
  SpaceFoe(this.p, this.hp, this.maxHp, this.boss);
  Offset p;
  int hp;
  final int maxHp;
  final bool boss;
}

class SpaceBolt {
  SpaceBolt(this.p, this.v, this.hostile);
  Offset p;
  final Offset v;
  final bool hostile;
}

class SpaceDrop {
  SpaceDrop(this.p, this.kind);
  Offset p;
  final int kind;
}

/// Small, original fictional arcade campaign. Touch to move; auto-fire.
/// All positions and abstract projectiles exist only inside the game canvas.
class SpaceShooterEngine extends ArcadeEngine {
  SpaceShooterEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  final List<SpaceFoe> foes = [];
  final List<SpaceBolt> bolts = [];
  final List<SpaceDrop> drops = [];
  Offset player = const Offset(50, 87);
  int wave = 1, lives = 3, kills = 0, spawned = 0;
  double elapsed = 0,
      spawnTimer = .8,
      fireTimer = .2,
      enemyTimer = 1.5,
      shield = 0,
      rapid = 0,
      invulnerable = 0;
  int get quota => 5 + wave * 2;
  @override
  String get id => 'space_shooter';
  @override
  String get title => 'Space Shooter';
  @override
  String get instruction =>
      'Drag your ship to dodge the alien drones. Auto-fire clears five waves and a final boss. Collect glowing Shield and Rapid pickups. Survive with three hull points.';
  @override
  String get environment => 'space';
  @override
  Color get accent => const Color(0xFF67E8F9);
  @override
  bool get realtime => true;
  @override
  String get status =>
      'Wave $wave/5 • Hull $lives${shield > 0 ? ' • Shield ${shield.ceil()}s' : ''}${rapid > 0 ? ' • Rapid ${rapid.ceil()}s' : ''}';
  @override
  List<(String, String)> get resultStats => [
    ('Wave', '$wave'),
    ('Drones cleared', '$kills'),
    ('Hull', '$lives'),
  ];
  @override
  void reset() {
    player = const Offset(50, 87);
    wave = 1;
    lives = 3;
    kills = 0;
    spawned = 0;
    elapsed = 0;
    spawnTimer = .8;
    fireTimer = .2;
    enemyTimer = 1.5;
    shield = 0;
    rapid = 0;
    invulnerable = 0;
    foes.clear();
    bolts.clear();
    drops.clear();
    score = 0;
    stage = 1;
    finished = false;
    won = false;
  }

  @override
  void pointer(Offset p) {
    player = Offset(
      p.dx.clamp(5, 95).toDouble(),
      p.dy.clamp(55, 95).toDouble(),
    );
  }

  @override
  void beginDrag(Offset p) => pointer(p);
  @override
  void drag(Offset from, Offset to) => pointer(to);
  @override
  void tap(Offset p) => pointer(p);
  void _damage() {
    if (invulnerable > 0) {
      return;
    }
    if (shield > 0) {
      shield = 0;
      invulnerable = .7;
      return;
    }
    lives = math.max(0, lives - 1);
    invulnerable = 1.2;
    if (lives == 0) {
      finished = true;
      won = false;
    }
  }

  void _step(double dt) {
    elapsed += dt;
    shield = math.max(0, shield - dt);
    rapid = math.max(0, rapid - dt);
    invulnerable = math.max(0, invulnerable - dt);
    spawnTimer -= dt;
    fireTimer -= dt;
    enemyTimer -= dt;
    if (spawned < quota && spawnTimer <= 0) {
      final boss = wave == 5 && spawned == quota - 1;
      final hp = boss ? 24 : 1 + wave ~/ 3;
      foes.add(
        SpaceFoe(Offset(10 + random.nextDouble() * 80, -5), hp, hp, boss),
      );
      spawned++;
      spawnTimer = math.max(.55, 1.2 - wave * .1);
    }
    if (fireTimer <= 0) {
      bolts.add(
        SpaceBolt(player + const Offset(0, -5), const Offset(0, -95), false),
      );
      fireTimer = rapid > 0 ? 0.12 : .27;
    }
    if (enemyTimer <= 0 && foes.isNotEmpty) {
      final e = foes[random.nextInt(foes.length)];
      if (e.p.dy > 0) {
        bolts.add(
          SpaceBolt(
            e.p + const Offset(0, 3),
            Offset(0, e.boss ? 30.0 : 24.0 + wave * 2.0),
            true,
          ),
        );
      }
      enemyTimer = 1.65 - wave * .15;
    }
    for (final e in foes) {
      final y = e.boss
          ? math.min(22.0, e.p.dy + 12 * dt)
          : e.p.dy + (8 + wave * 2.2) * dt;
      final x = e.boss
          ? 50 + math.sin(elapsed * .7) * 26
          : (e.p.dx + math.sin(elapsed * 2 + e.p.dy * .2) * 7 * dt)
                .clamp(5, 95)
                .toDouble();
      e.p = Offset(x, y);
    }
    for (final bolt in bolts) {
      bolt.p += bolt.v * dt;
    }
    final spent = <SpaceBolt>{};
    for (final b in bolts) {
      if (b.hostile) {
        if ((player - b.p).distance < 4) {
          _damage();
          spent.add(b);
        }
        continue;
      }
      for (final e in foes) {
        if (e.hp > 0 && (b.p - e.p).distance < (e.boss ? 10 : 5)) {
          e.hp--;
          spent.add(b);
          break;
        }
      }
    }
    bolts.removeWhere(
      (b) =>
          spent.contains(b) ||
          b.p.dy < -12 ||
          b.p.dy > 110 ||
          b.p.dx < -10 ||
          b.p.dx > 110,
    );
    foes.removeWhere((e) {
      if (e.hp <= 0) {
        kills++;
        score += e.boss ? 250 : 25;
        if (kills % 4 == 0) {
          drops.add(SpaceDrop(e.p, (kills ~/ 4) % 2));
        }
        return true;
      }
      if ((player - e.p).distance < (e.boss ? 11 : 8) || e.p.dy > 104) {
        _damage();
        return true;
      }
      return false;
    });
    for (final p in drops) {
      p.p += Offset(0, 16 * dt);
    }
    drops.removeWhere((d) {
      if ((d.p - player).distance < 7) {
        if (d.kind == 0) {
          shield = 8;
        } else {
          rapid = 7;
        }
        score += 15;
        return true;
      }
      return d.p.dy > 105;
    });
    if (finished) {
      return;
    }
    if (spawned >= quota && foes.isEmpty) {
      if (wave == 5) {
        finished = true;
        won = true;
        score += lives * 100;
      } else {
        wave++;
        stage = wave;
        spawned = 0;
        spawnTimer = 1.3;
        enemyTimer = 1;
        bolts.removeWhere((b) => b.hostile);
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
      wave < 3
          ? const Color(0xFF11152E)
          : wave < 5
          ? const Color(0xFF211A40)
          : const Color(0xFF321D42),
    );
    for (var i = 0; i < 38; i++) {
      final y = (i * 23 + elapsed * (5 + i % 4 * 3)) % 100;
      PixelArt.rect(
        c,
        Rect.fromLTWH(
          (i * 37 % 100).toDouble(),
          y,
          i % 5 == 0 ? 0.8 : .36,
          i % 5 == 0 ? 1 : .45,
        ),
        const Color(0xFFB4BEDA),
      );
    }
    for (final e in foes) {
      final r = Rect.fromCenter(
        center: e.p,
        width: e.boss ? 21 : 11,
        height: e.boss ? 19 : 11,
      );
      paintActionSprite(
        c,
        e.boss ? 'boss' : 'enemy',
        r,
        fallback: const Color(0xFFF472B6),
      );
      if (e.maxHp > 1) {
        PixelArt.rect(
          c,
          Rect.fromLTWH(r.left, r.top - 1.8, r.width, 1.2),
          const Color(0xFF38294A),
        );
        PixelArt.rect(
          c,
          Rect.fromLTWH(r.left, r.top - 1.8, r.width * e.hp / e.maxHp, 1.2),
          const Color(0xFF86EFAC),
        );
      }
    }
    for (final b in bolts) {
      PixelArt.orb(
        c,
        b.p,
        b.hostile ? 1.3 : .8,
        b.hostile ? const Color(0xFFF472B6) : accent,
      );
    }
    for (final d in drops) {
      PixelArt.orb(
        c,
        d.p,
        3.5,
        d.kind == 0 ? const Color(0xFF67E8F9) : const Color(0xFFFFCB59),
      );
      PixelArt.label(
        c,
        d.kind == 0 ? 'S' : 'R',
        d.p,
        size: 4,
        color: const Color(0xFF10101C),
      );
    }
    if (invulnerable == 0 || ((elapsed * 12).floor().isEven)) {
      paintActionSprite(
        c,
        'ship',
        Rect.fromCenter(center: player, width: 11, height: 12),
        fallback: accent,
      );
    }
    if (shield > 0) {
      c.drawCircle(
        player,
        8,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = .9,
      );
    }
    if (rapid > 0) {
      PixelArt.label(
        c,
        'RAPID',
        player + const Offset(0, 8),
        size: 3.5,
        color: const Color(0xFFFFCB59),
      );
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'player': [player.dx, player.dy],
    'wave': wave,
    'lives': lives,
    'kills': kills,
    'spawned': spawned,
    'score': score,
    'elapsed': elapsed,
    'spawn': spawnTimer,
    'fire': fireTimer,
    'enemyFire': enemyTimer,
    'shield': shield,
    'rapid': rapid,
    'inv': invulnerable,
    'foes': [
      for (final e in foes) [e.p.dx, e.p.dy, e.hp, e.maxHp, e.boss],
    ],
    'bolts': [
      for (final b in bolts) [b.p.dx, b.p.dy, b.v.dx, b.v.dy, b.hostile],
    ],
    'drops': [
      for (final d in drops) [d.p.dx, d.p.dy, d.kind],
    ],
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final w = m['wave'] as int,
          l = m['lives'] as int,
          k = m['kills'] as int,
          n = m['spawned'] as int,
          s = m['score'] as int;
      double numv(String key) => (m[key] as num).toDouble();
      final time = numv('elapsed'),
          st = numv('spawn'),
          ft = numv('fire'),
          et = numv('enemyFire'),
          sh = numv('shield'),
          ra = numv('rapid'),
          inv = numv('inv');
      Offset vec(List a, int from) =>
          Offset((a[from] as num).toDouble(), (a[from + 1] as num).toDouble());
      bool valid(Offset p) => p.dx.isFinite && p.dy.isFinite;
      final p = vec(m['player'] as List, 0);
      if (m['v'] != 1 ||
          w < 1 ||
          w > 5 ||
          l < 1 ||
          l > 3 ||
          k < 0 ||
          n < 0 ||
          n > 5 + w * 2 ||
          s < 0 ||
          [time, st, ft, et, sh, ra, inv].any((v) => !v.isFinite) ||
          time < 0 ||
          sh < 0 ||
          sh > 8 ||
          ra < 0 ||
          ra > 7 ||
          inv < 0 ||
          inv > 1.2 ||
          !valid(p) ||
          p.dx < 5 ||
          p.dx > 95 ||
          p.dy < 55 ||
          p.dy > 95) {
        return false;
      }
      final f = <SpaceFoe>[], b = <SpaceBolt>[], d = <SpaceDrop>[];
      for (final a in m['foes'] as List) {
        final pos = vec(a, 0),
            hp = a[2] as int,
            max = a[3] as int,
            boss = a[4] as bool;
        if (!valid(pos) ||
            pos.dy < -5 ||
            pos.dy > 104 ||
            hp < 1 ||
            hp > max ||
            max > 24) {
          return false;
        }
        f.add(SpaceFoe(pos, hp, max, boss));
      }
      for (final a in m['bolts'] as List) {
        final pos = vec(a, 0), vel = vec(a, 2);
        if (!valid(pos) || !valid(vel) || vel.distance > 100) {
          return false;
        }
        b.add(SpaceBolt(pos, vel, a[4] as bool));
      }
      for (final a in m['drops'] as List) {
        final pos = vec(a, 0), kind = a[2] as int;
        if (!valid(pos) || kind < 0 || kind > 1) {
          return false;
        }
        d.add(SpaceDrop(pos, kind));
      }
      if (f.length > n || b.length > 70 || d.length > 20) {
        return false;
      }
      player = p;
      wave = w;
      lives = l;
      kills = k;
      spawned = n;
      score = s;
      elapsed = time;
      spawnTimer = st;
      fireTimer = ft;
      enemyTimer = et;
      shield = sh;
      rapid = ra;
      invulnerable = inv;
      stage = w;
      foes
        ..clear()
        ..addAll(f);
      bolts
        ..clear()
        ..addAll(b);
      drops
        ..clear()
        ..addAll(d);
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
