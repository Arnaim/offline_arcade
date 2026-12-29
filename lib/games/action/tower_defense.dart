import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/action_sprites.dart';

class DefenseTower {
  DefenseTower(
    this.cell,
    this.kind, {
    this.level = 1,
    this.invested = 0,
    this.cooldown = 0,
  });
  final int cell, kind;
  int level, invested;
  double cooldown;
  double get range => 27 + level * 3;
  double get damage => kind == 0 ? 9 + level * 6 : 5 + level * 3;
  double get interval => kind == 0 ? 0.55 : .9;
}

class DefenseEnemy {
  DefenseEnemy(
    this.progress,
    this.hp,
    this.maxHp, {
    this.slow = 0,
    this.boss = false,
  });
  double progress, hp, slow;
  final double maxHp;
  final bool boss;
}

class TowerDefenseEngine extends ArcadeEngine {
  static const path = [
    24,
    25,
    26,
    18,
    10,
    11,
    12,
    20,
    28,
    36,
    37,
    38,
    46,
    54,
    55,
  ];
  final List<DefenseTower> towers = [];
  final List<DefenseEnemy> enemies = [];
  int wave = 0, coins = 130, lives = 15, kills = 0, spawned = 0, selected = -1;
  double timer = 0;
  bool running = false;
  @override
  String get id => 'tower_defense';
  @override
  String get title => 'Tower Defense';
  @override
  String get environment => 'jungle';
  @override
  Color get accent => const Color(0xFFFFCB59);
  @override
  String get instruction =>
      'Select an empty grass tile and build Bolt or Frost towers. Start waves when ready, upgrade with earned coins, and stop the creatures before they reach the exit. Survive ten waves.';
  @override
  bool get realtime => true;
  @override
  String get status => 'Wave $wave/10 • Coins $coins • Lives $lives';
  @override
  List<String> get controls => [
    if (!running) 'Start wave',
    if (selected >= 0 && !path.contains(selected) && _at(selected) == null) ...[
      'Bolt 55',
      'Frost 75',
    ],
    if (selected >= 0 && _at(selected) != null) ...[
      if (_at(selected)!.level < 3) 'Upgrade ${upgradeCost(_at(selected)!)}',
      'Sell',
    ],
  ];
  @override
  List<(String, String)> get resultStats => [
    ('Kills', '$kills'),
    ('Waves', '$wave'),
    ('Lives', '$lives'),
  ];
  @override
  void reset() {
    towers.clear();
    enemies.clear();
    wave = 0;
    coins = 130;
    lives = 15;
    kills = 0;
    spawned = 0;
    selected = -1;
    timer = 0;
    running = false;
    score = 0;
    stage = 1;
    finished = false;
    won = false;
  }

  DefenseTower? _at(int cell) =>
      towers.where((t) => t.cell == cell).firstOrNull;
  static int upgradeCost(DefenseTower t) => 25 + t.level * 25;
  static Offset center(int cell) =>
      Offset((cell % 8 + .5) * 12.5, (cell ~/ 8 + .5) * 12.5);
  static Offset position(double progress) {
    final p = progress.clamp(0.0, path.length - 1.0);
    final i = p.floor();
    if (i >= path.length - 1) {
      return center(path.last);
    }
    return Offset.lerp(center(path[i]), center(path[i + 1]), p - i)!;
  }

  int get count => 5 + wave * 2;
  bool build(int cell, int kind) {
    final cost = kind == 0 ? 55 : 75;
    if (finished ||
        cell < 0 ||
        cell >= 64 ||
        path.contains(cell) ||
        _at(cell) != null ||
        !(kind == 0 || kind == 1) ||
        coins < cost) {
      return false;
    }
    coins -= cost;
    towers.add(DefenseTower(cell, kind, invested: cost));
    return true;
  }

  bool upgrade(int cell) {
    final t = _at(cell);
    if (t == null || t.level >= 3 || coins < upgradeCost(t) || finished) {
      return false;
    }
    final cost = upgradeCost(t);
    coins -= cost;
    t.invested += cost;
    t.level++;
    return true;
  }

  bool sell(int cell) {
    final t = _at(cell);
    if (t == null || finished) {
      return false;
    }
    coins += t.invested ~/ 2;
    towers.remove(t);
    return true;
  }

  void startWave() {
    if (running || finished || wave >= 10) {
      return;
    }
    wave++;
    stage = wave;
    running = true;
    spawned = 0;
    timer = .3;
  }

  @override
  void tap(Offset p) {
    if (p.dx >= 0 && p.dx < 100 && p.dy >= 0 && p.dy < 100) {
      selected = (p.dy / 12.5).floor() * 8 + (p.dx / 12.5).floor();
    }
  }

  @override
  void command(String label) {
    if (label == 'Start wave') {
      startWave();
    } else if (label == 'Bolt 55') {
      build(selected, 0);
    } else if (label == 'Frost 75') {
      build(selected, 1);
    } else if (label.startsWith('Upgrade')) {
      upgrade(selected);
    } else if (label == 'Sell') {
      sell(selected);
    }
  }

  void _step(double dt) {
    if (!running) {
      return;
    }
    timer = math.max(0, timer - dt);
    if (spawned < count && timer <= 0) {
      final boss = wave % 5 == 0 && spawned == count - 1;
      final hp = (17 + wave * 7) * (boss ? 3.0 : 1.0);
      enemies.add(DefenseEnemy(0, hp, hp, boss: boss));
      spawned++;
      timer = math.max(.45, 1.2 - wave * .055);
    }
    for (final enemy in enemies) {
      enemy.slow = math.max(0, enemy.slow - dt);
      enemy.progress += (.72 + wave * .045) * (enemy.slow > 0 ? 0.54 : 1) * dt;
    }
    for (final tower in towers) {
      tower.cooldown = math.max(0, tower.cooldown - dt);
      if (tower.cooldown > 0) {
        continue;
      }
      DefenseEnemy? target;
      for (final e in enemies) {
        if (e.hp > 0 &&
            e.progress < path.length - 1 &&
            (position(e.progress) - center(tower.cell)).distance <=
                tower.range &&
            (target == null || e.progress > target.progress)) {
          target = e;
        }
      }
      if (target != null) {
        target.hp -= tower.damage;
        tower.cooldown = tower.interval;
        if (tower.kind == 1) {
          target.slow = 1.4;
        }
      }
    }
    enemies.removeWhere((e) {
      if (e.hp <= 0) {
        kills++;
        coins += 17 + wave;
        score += e.boss ? 60 : 12;
        return true;
      }
      if (e.progress >= path.length - 1) {
        lives = math.max(0, lives - (e.boss ? 3 : 1));
        return true;
      }
      return false;
    });
    if (lives == 0) {
      finished = true;
      won = false;
      running = false;
      return;
    }
    if (spawned >= count && enemies.isEmpty) {
      coins += 35 + wave * 3;
      score += 50;
      running = false;
      if (wave == 10) {
        finished = true;
        won = true;
        score += lives * 25;
      }
    }
  }

  @override
  void tick(double seconds) {
    if (!running || finished || seconds <= 0 || !seconds.isFinite) {
      return;
    }
    final steps = math.max(1, (seconds * 60).ceil());
    for (var i = 0; i < steps && running && !finished; i++) {
      _step(seconds / steps);
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var i = 0; i < 64; i++)
      BoardTarget(
        PixelArt.cell(i ~/ 8, i % 8, 8, 8),
        'Row ${i ~/ 8 + 1}, column ${i % 8 + 1}: ${path.contains(i)
            ? 'path'
            : _at(i) == null
            ? 'buildable'
            : 'tower level ${_at(i)!.level}'}',
        selected: selected == i,
      ),
  ];
  @override
  void paint(Canvas c) {
    for (var i = 0; i < 64; i++) {
      final r = PixelArt.cell(i ~/ 8, i % 8, 8, 8, inset: .35);
      PixelArt.rect(
        c,
        r,
        path.contains(i)
            ? const Color(0xFFB18C5C)
            : (i % 2 == 0 ? const Color(0xFF296244) : const Color(0xFF24543E)),
      );
      if (i == selected) {
        c.drawRect(
          r,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = .7,
        );
      }
    }
    PixelArt.label(c, 'IN', center(path.first), size: 3.5);
    PixelArt.label(c, 'EXIT', center(path.last), size: 3.4);
    for (final t in towers) {
      final p = center(t.cell);
      if (t.cell == selected) {
        c.drawCircle(
          p,
          t.range,
          Paint()
            ..color = const Color(0x40FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .6,
        );
      }
      PixelArt.tile(
        c,
        Rect.fromCenter(center: p, width: 9, height: 9),
        t.kind == 0 ? accent : const Color(0xFF67E8F9),
      );
      PixelArt.label(
        c,
        t.kind == 0 ? 'B${t.level}' : 'F${t.level}',
        p,
        size: 3.4,
        color: const Color(0xFF10101C),
      );
    }
    for (final e in enemies) {
      final p = position(e.progress),
          r = Rect.fromCenter(
            center: p,
            width: e.boss ? 11 : 8,
            height: e.boss ? 11 : 8,
          );
      paintActionSprite(
        c,
        e.boss ? 'bat' : 'slime',
        r,
        fallback: e.slow > 0
            ? const Color(0xFF67E8F9)
            : const Color(0xFFE8796A),
      );
      PixelArt.rect(
        c,
        Rect.fromLTWH(r.left, r.top - 1.5, r.width, 1.1),
        const Color(0xFF10101C),
      );
      PixelArt.rect(
        c,
        Rect.fromLTWH(
          r.left,
          r.top - 1.5,
          r.width * (e.hp / e.maxHp).clamp(0, 1),
          1.1,
        ),
        const Color(0xFF86EFAC),
      );
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'wave': wave,
    'coins': coins,
    'lives': lives,
    'kills': kills,
    'score': score,
    'spawned': spawned,
    'timer': timer,
    'running': running,
    'towers': [
      for (final t in towers) [t.cell, t.kind, t.level, t.invested, t.cooldown],
    ],
    'enemies': [
      for (final e in enemies) [e.progress, e.hp, e.maxHp, e.slow, e.boss],
    ],
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final w = m['wave'] as int,
          c = m['coins'] as int,
          l = m['lives'] as int,
          k = m['kills'] as int,
          s = m['score'] as int,
          n = m['spawned'] as int,
          r = m['running'] as bool;
      final time = (m['timer'] as num).toDouble();
      if (m['v'] != 1 ||
          w < 0 ||
          w > 10 ||
          c < 0 ||
          l < 1 ||
          l > 15 ||
          k < 0 ||
          s < 0 ||
          n < 0 ||
          n > 5 + w * 2 ||
          !time.isFinite ||
          time < -10 ||
          time > 2) {
        return false;
      }
      final ts = <DefenseTower>[], es = <DefenseEnemy>[];
      for (final row in m['towers'] as List) {
        final a = List<num>.from(row);
        if (a.length != 5 || a.any((n) => !n.isFinite)) {
          return false;
        }
        final cell = a[0].toInt(),
            kind = a[1].toInt(),
            level = a[2].toInt(),
            invested = a[3].toInt(),
            cd = a[4].toDouble();
        if (cell < 0 ||
            cell >= 64 ||
            path.contains(cell) ||
            ts.any((t) => t.cell == cell) ||
            kind < 0 ||
            kind > 1 ||
            level < 1 ||
            level > 3 ||
            invested < 55 ||
            invested > 200 ||
            cd < 0 ||
            cd > 2) {
          return false;
        }
        ts.add(
          DefenseTower(
            cell,
            kind,
            level: level,
            invested: invested,
            cooldown: cd,
          ),
        );
      }
      for (final row in m['enemies'] as List) {
        final a = row as List;
        if (a.length != 5) {
          return false;
        }
        final p = (a[0] as num).toDouble(),
            hp = (a[1] as num).toDouble(),
            max = (a[2] as num).toDouble(),
            slow = (a[3] as num).toDouble(),
            boss = a[4] as bool;
        if ([p, hp, max, slow].any((v) => !v.isFinite) ||
            p < 0 ||
            p >= path.length - 1 ||
            hp <= 0 ||
            hp > max ||
            max > 300 ||
            slow < 0 ||
            slow > 2) {
          return false;
        }
        es.add(DefenseEnemy(p, hp, max, slow: slow, boss: boss));
      }
      if (!r && es.isNotEmpty ||
          es.length > n ||
          ts.length > 64 - path.length) {
        return false;
      }
      wave = w;
      coins = c;
      lives = l;
      kills = k;
      score = s;
      spawned = n;
      running = r;
      timer = time;
      stage = math.max(1, w);
      selected = -1;
      towers
        ..clear()
        ..addAll(ts);
      enemies
        ..clear()
        ..addAll(es);
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
