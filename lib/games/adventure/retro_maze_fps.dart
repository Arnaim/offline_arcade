import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/adventure_sprites.dart';

class MazeDrone {
  MazeDrone(this.position, this.hp);
  Offset position;
  int hp;
}

/// A fictional sci-fi maze viewed through a bounded tile raycaster.
/// Pulses are abstract game interactions with drones, not a weapon model.
class RetroMazeFpsEngine extends ArcadeEngine {
  static const maps = [
    [
      '##########',
      '#S...#...#',
      '#.##.#.#.#',
      '#....R.#.#',
      '#.####.#.#',
      '#....#...#',
      '####.#.###',
      '#R.......#',
      '#...##..E#',
      '##########',
    ],
    [
      '##########',
      '#S..#....#',
      '#.#.#.##.#',
      '#.#...R#.#',
      '#.###.##.#',
      '#...#....#',
      '#.#.#.##.#',
      '#.R...#..#',
      '#...#..RE#',
      '##########',
    ],
    [
      '##########',
      '#S...#...#',
      '#.##.#.#.#',
      '#..R...#.#',
      '###.##.#.#',
      '#...#..R.#',
      '#.#.#.##.#',
      '#.#....#.#',
      '#..R.#..E#',
      '##########',
    ],
  ];
  static const fov = math.pi * 0.39, rayCount = 64;
  @override
  String get id => 'retro_maze_fps';
  @override
  String get title => 'Retro Maze FPS';
  @override
  String get instruction =>
      'Explore three first-person sci-fi mazes. Hold direction controls, swipe to turn, and tap Pulse to disable drones. Reach the glowing exit.';
  @override
  String get environment => 'lab';
  @override
  Color get accent => const Color(0xFF67E8F9);
  @override
  bool get realtime => true;
  final drones = <MazeDrone>[];
  final held = <String>{};
  Offset player = const Offset(1.5, 1.5), exit = const Offset(8.5, 8.5);
  double heading = 0, pulse = 0, flash = 0, hurt = 0;
  int hp = 5, disabled = 0;
  List<String> get map => maps[stage - 1];
  @override
  String get status => finished
      ? (won ? 'Lab escaped' : 'Scout disabled')
      : 'Lab $stage / 3 · Hull $hp · Drones ${drones.length}';
  @override
  List<String> get controls => ['Left', 'Forward', 'Back', 'Right', 'Pulse'];
  @override
  List<String> get holdControls => ['Left', 'Forward', 'Back', 'Right'];
  @override
  List<(String, String)> get resultStats => [
    ('Labs escaped', won ? '3' : '${stage - 1}'),
    ('Drones disabled', '$disabled'),
    ('Hull', '$hp'),
  ];
  @override
  void reset() {
    score = disabled = 0;
    stage = 1;
    hp = 5;
    finished = won = false;
    _load();
  }

  void _load() {
    drones.clear();
    held.clear();
    heading = pulse = flash = hurt = 0;
    for (var y = 0; y < map.length; y++) {
      for (var x = 0; x < map[y].length; x++) {
        final p = Offset(x + 0.5, y + 0.5);
        switch (map[y][x]) {
          case 'S':
            player = p;
            break;
          case 'E':
            exit = p;
            break;
          case 'R':
            drones.add(MazeDrone(p, stage == 3 ? 2 : 1));
            break;
        }
      }
    }
  }

  bool wallAt(int x, int y) =>
      y < 0 ||
      y >= map.length ||
      x < 0 ||
      x >= map[y].length ||
      map[y][x] == '#';
  bool walkable(Offset p, {double radius = 0.18}) {
    for (final x in [-radius, radius]) {
      for (final y in [-radius, radius]) {
        if (wallAt((p.dx + x).floor(), (p.dy + y).floor())) {
          return false;
        }
      }
    }
    return true;
  }

  static double wrap(double angle) =>
      (angle + math.pi) % (2 * math.pi) - math.pi;

  /// Ray distance to the next opaque game-map tile, for graphics/occlusion.
  double rayDistance(Offset origin, double angle) {
    final dx = math.cos(angle), dy = math.sin(angle);
    var x = origin.dx.floor(), y = origin.dy.floor();
    final fx = dx >= 0 ? 1 : -1, fy = dy >= 0 ? 1 : -1;
    final deltaX = dx.abs() < 1e-9 ? 1e9 : 1 / dx.abs(),
        deltaY = dy.abs() < 1e-9 ? 1e9 : 1 / dy.abs();
    var sideX = (dx >= 0 ? x + 1 - origin.dx : origin.dx - x) * deltaX;
    var sideY = (dy >= 0 ? y + 1 - origin.dy : origin.dy - y) * deltaY;
    var dist = 0.0;
    for (var i = 0; i < 32; i++) {
      if (sideX < sideY) {
        dist = sideX;
        sideX += deltaX;
        x += fx;
      } else {
        dist = sideY;
        sideY += deltaY;
        y += fy;
      }
      if (wallAt(x, y)) {
        return math.max(0.01, dist);
      }
    }
    return 16;
  }

  @override
  void commandDown(String label) {
    if (!finished && holdControls.contains(label)) {
      held.add(label);
    }
  }

  @override
  void commandUp(String label) {
    held.remove(label);
  }

  @override
  void cancelDrag() {
    held.clear();
  }

  @override
  void tap(Offset p) => command('Pulse');
  @override
  void drag(Offset from, Offset to) {
    if (!finished) {
      heading = wrap(heading + (to.dx - from.dx) * 0.025);
    }
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label == 'Left') {
      heading = wrap(heading - 0.13);
    }
    if (label == 'Right') {
      heading = wrap(heading + 0.13);
    }
    if (label == 'Forward') {
      _move(0.20);
    }
    if (label == 'Back') {
      _move(-0.20);
    }
    if (label == 'Pulse' && pulse <= 0) {
      pulse = 0.32;
      flash = 0.13;
      MazeDrone? target;
      var best = 14.0;
      for (final d in drones) {
        final offset = d.position - player,
            angle = math.atan2(offset.dy, offset.dx),
            dist = offset.distance;
        if (wrap(angle - heading).abs() < 0.18 &&
            dist < best &&
            rayDistance(player, angle) > dist - 0.05) {
          target = d;
          best = dist;
        }
      }
      if (target != null) {
        target.hp--;
        if (target.hp <= 0) {
          drones.remove(target);
          disabled++;
          score += 100;
        }
      }
    }
  }

  void _move(double amount) {
    final v = Offset(math.cos(heading), math.sin(heading)) * amount;
    final x = player + Offset(v.dx, 0), y = Offset(player.dx, player.dy + v.dy);
    if (walkable(x)) {
      player = x;
    }
    final next = Offset(player.dx, y.dy);
    if (walkable(next)) {
      player = next;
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
      pulse = math.max(0.0, pulse - dt);
      flash = math.max(0.0, flash - dt);
      hurt = math.max(0.0, hurt - dt);
      final turn =
          (held.contains('Right') ? 1 : 0) - (held.contains('Left') ? 1 : 0);
      heading = wrap(heading + turn * 2.1 * dt);
      final move =
          (held.contains('Forward') ? 1 : 0) - (held.contains('Back') ? 1 : 0);
      if (move != 0) {
        _move(move * 2.2 * dt);
      }
      for (final d in drones) {
        final delta = player - d.position, dist = delta.distance;
        if (dist < 5 &&
            dist > 0.42 &&
            rayDistance(d.position, math.atan2(delta.dy, delta.dx)) >
                dist - 0.04) {
          final p =
              d.position +
              delta / dist * math.min(dist, dt * (0.52 + stage * 0.05));
          if (walkable(p, radius: 0.12)) {
            d.position = p;
          }
        }
        if ((d.position - player).distance < 0.8 && hurt == 0) {
          hp--;
          hurt = 1.2;
          if (hp <= 0) {
            finished = true;
            won = false;
            held.clear();
            break;
          }
        }
      }
      if (!finished && drones.isEmpty && (exit - player).distance < 0.72) {
        score += 300;
        if (stage == 3) {
          finished = won = true;
          held.clear();
        } else {
          stage++;
          hp = math.min(5, hp + 1);
          _load();
        }
      }
    }
  }

  @override
  void paint(Canvas c) {
    final wallColor = [
      const Color(0xFF577F94),
      const Color(0xFF87628D),
      const Color(0xFF3B927D),
    ][stage - 1];
    PixelArt.rect(
      c,
      const Rect.fromLTWH(0, 0, 100, 46),
      const Color(0xFF162235),
    );
    PixelArt.rect(
      c,
      const Rect.fromLTWH(0, 46, 100, 54),
      const Color(0xFF272A38),
    );
    for (var i = 0; i < 10; i++) {
      final y = 47 + math.pow(i / 10, 2).toDouble() * 53;
      PixelArt.rect(c, Rect.fromLTWH(0, y, 100, 0.35), const Color(0xFF3A3D4D));
    }
    final depth = <double>[];
    final plane = math.tan(fov / 2);
    for (var i = 0; i < rayCount; i++) {
      final rel = math.atan((2 * (i + 0.5) / rayCount - 1) * plane);
      final dist = rayDistance(player, heading + rel) * math.cos(rel);
      depth.add(dist);
      final h = math.min(125.0, 68 / dist), x = i * 100 / rayCount;
      final shade = (dist / 12).clamp(0.0, 0.83).toDouble();
      final color = Color.lerp(wallColor, const Color(0xFF101828), shade)!;
      PixelArt.rect(
        c,
        Rect.fromLTWH(x, 46 - h / 2, 100 / rayCount + 0.15, h),
        color,
      );
      if (i % 5 == 0) {
        PixelArt.rect(
          c,
          Rect.fromLTWH(x, 46 - h / 2, 0.25, h),
          color.withValues(alpha: 0.65),
        );
      }
      PixelArt.rect(
        c,
        Rect.fromLTWH(x, 46 + h / 2 - 0.45, 100 / rayCount + 0.15, 0.45),
        const Color(0xFF23364A),
      );
    }
    final sprites = <({Offset p, String kind})>[
      for (final d in drones) (p: d.position, kind: 'robot'),
      (p: exit, kind: drones.isEmpty ? 'open' : 'locked'),
    ];
    sprites.sort(
      (a, b) => (b.p - player).distance.compareTo((a.p - player).distance),
    );
    for (final sprite in sprites) {
      final d = sprite.p - player, rel = wrap(math.atan2(d.dy, d.dx) - heading);
      if (rel.abs() > fov / 2 + 0.25) {
        continue;
      }
      final z = d.distance * math.cos(rel);
      if (z < 0.15) {
        continue;
      }
      final screenX = 50 + math.tan(rel) / plane * 50;
      final isDrone = sprite.kind == 'robot';
      final h = math.min(85.0, (isDrone ? 39 : 59) / z),
          w = h * (isDrone ? 1.2 : 0.55);
      final rect = Rect.fromCenter(
        center: Offset(screenX, 46 + (isDrone ? 5 : 0) / z),
        width: w,
        height: h,
      );
      final clip = Path();
      for (var i = 0; i < rayCount; i++) {
        final x = i * 100 / rayCount;
        if (z < depth[i] + 0.10 &&
            x + 100 / rayCount > rect.left &&
            x < rect.right) {
          clip.addRect(Rect.fromLTWH(x, 0, 100 / rayCount + 0.1, 100));
        }
      }
      c.save();
      c.clipPath(clip);
      if (isDrone) {
        paintAdventureSprite(c, 'robot', rect, fallback: Colors.redAccent);
      } else {
        PixelArt.tile(
          c,
          rect,
          sprite.kind == 'open'
              ? const Color(0xFF2BAF8F)
              : const Color(0xFF794F55),
        );
        PixelArt.label(
          c,
          sprite.kind == 'open' ? 'EXIT' : 'LOCK',
          rect.center,
          size: (h * 0.15).clamp(1.0, 5.0).toDouble(),
        );
      }
      c.restore();
    }
    paintAdventureSprite(
      c,
      'cursor',
      const Rect.fromLTWH(46, 42, 8, 8),
      fallback: Colors.white,
    );
    if (flash > 0) {
      c.drawCircle(
        const Offset(50, 46),
        9,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
    if (hurt > 0) {
      c.drawRect(
        const Rect.fromLTWH(1, 1, 98, 98),
        Paint()
          ..color = Colors.redAccent.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    _miniMap(c);
    for (var i = 0; i < 5; i++) {
      PixelArt.tile(
        c,
        Rect.fromLTWH(68 + i * 5.4, 4, 4.5, 3),
        i < hp ? accent : const Color(0xFF28384B),
      );
    }
  }

  void _miniMap(Canvas c) {
    const cell = 2.35;
    PixelArt.rect(
      c,
      const Rect.fromLTWH(2, 2, 26, 26),
      const Color(0xDD111D2F),
    );
    for (var y = 0; y < map.length; y++) {
      for (var x = 0; x < map[y].length; x++) {
        if (wallAt(x, y)) {
          PixelArt.rect(
            c,
            Rect.fromLTWH(3 + x * cell, 3 + y * cell, cell, cell),
            const Color(0xFF6E7183),
          );
        }
      }
    }
    PixelArt.rect(
      c,
      Rect.fromCenter(
        center: Offset(3 + exit.dx * cell, 3 + exit.dy * cell),
        width: 2,
        height: 2,
      ),
      drones.isEmpty ? Colors.greenAccent : Colors.redAccent,
    );
    final p = Offset(3 + player.dx * cell, 3 + player.dy * cell);
    c.drawCircle(p, 1.0, Paint()..color = accent);
    c.drawLine(
      p,
      p + Offset(math.cos(heading), math.sin(heading)) * 2.3,
      Paint()
        ..color = accent
        ..strokeWidth = 0.8,
    );
  }

  @override
  String save() => jsonEncode({
    's': stage,
    'p': [player.dx, player.dy],
    'h': heading,
    'p2': pulse,
    'f': flash,
    'hurt': hurt,
    'hp': hp,
    'd': disabled,
    'score': score,
    'm': drones.map((d) => [d.position.dx, d.position.dy, d.hp]).toList(),
    'done': finished,
    'won': won,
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
      final s = j['s'] as int,
          p = vec(j['p']),
          h = n('h'),
          p2 = n('p2'),
          f = n('f'),
          hu = n('hurt'),
          health = j['hp'] as int,
          d = j['d'] as int,
          sc = j['score'] as int,
          done = j['done'] as bool,
          w = j['won'] as bool;
      if (s < 1 ||
          s > 3 ||
          health < 0 ||
          health > 5 ||
          d < 0 ||
          sc < 0 ||
          [h, p2, f, hu].any((v) => !v.isFinite) ||
          !p.isFinite) {
        return false;
      }
      final m = (j['m'] as List).map((v) {
        final l = v as List;
        return MazeDrone(vec(l), l[2] as int);
      }).toList();
      bool valid(Offset p) =>
          p.isFinite &&
          p.dy >= 0 &&
          p.dy < maps[s - 1].length &&
          p.dx >= 0 &&
          p.dx < maps[s - 1][p.dy.floor()].length &&
          maps[s - 1][p.dy.floor()][p.dx.floor()] != '#';
      if (!valid(p) ||
          m.length > 4 ||
          m.any((v) => !valid(v.position) || v.hp < 1 || v.hp > 2)) {
        return false;
      }
      stage = s;
      _load();
      player = p;
      heading = h;
      pulse = p2;
      flash = f;
      hurt = hu;
      hp = health;
      disabled = d;
      score = sc;
      drones
        ..clear()
        ..addAll(m);
      finished = done;
      won = w;
      return true;
    } catch (_) {
      return false;
    }
  }
}
