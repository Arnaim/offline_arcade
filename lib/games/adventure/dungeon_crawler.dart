import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/adventure_sprites.dart';

class DungeonMonster {
  DungeonMonster(this.cell, this.hp, this.kind);
  int cell, hp;
  final int kind;
}

class DungeonCrawlerEngine extends ArcadeEngine {
  static const size = 9;
  static const maps = [
    [
      '#########',
      '#S..#..E#',
      '#.#.#.#.#',
      '#.#...#.#',
      '#G..#...#',
      '###.#.#.#',
      '#H..C.K.#',
      '#...G...#',
      '#########',
    ],
    [
      '#########',
      '#S...#..#',
      '#.##.#K.#',
      '#....#..#',
      '#.#G...##',
      '#.#.###E#',
      '#.H...#.#',
      '#C..G...#',
      '#########',
    ],
    [
      '#########',
      '#S.#...E#',
      '#..#.##.#',
      '#....G..#',
      '###.###.#',
      '#H..C...#',
      '#.#.###.#',
      '#K..B...#',
      '#########',
    ],
  ];
  @override
  String get id => 'dungeon_crawler';
  @override
  String get title => 'Dungeon Crawler';
  @override
  String get instruction =>
      'Move one tile per turn. Bump monsters to battle, find keys and treasure, and use potions to clear three dungeons.';
  @override
  String get environment => 'dungeon';
  @override
  Color get accent => const Color(0xFFFFCB59);
  int player = 10,
      hp = 7,
      potions = 1,
      attack = 1,
      turns = 0,
      kills = 0,
      treasure = 0;
  bool keyFound = false;
  final monsters = <DungeonMonster>[];
  final items = <int, String>{};
  String note = 'Find the key';
  List<String> get map => maps[stage - 1];
  bool wall(int cell) =>
      cell < 0 || cell >= size * size || map[cell ~/ size][cell % size] == '#';
  static List<int> neighbors(int c) => [
    if (c % size > 0) c - 1,
    if (c % size < size - 1) c + 1,
    if (c ~/ size > 0) c - size,
    if (c ~/ size < size - 1) c + size,
  ];
  static int distance(int a, int b) =>
      (a % size - b % size).abs() + (a ~/ size - b ~/ size).abs();
  @override
  String get status =>
      'Floor $stage / 3 · HP $hp/7 · ${keyFound ? 'Key ✓' : 'Find key'} · $note';
  @override
  List<String> get controls => ['↑', '←', '↓', '→', 'Potion ($potions)'];
  @override
  List<(String, String)> get resultStats => [
    ('Floors cleared', won ? '3' : '${stage - 1}'),
    ('Monsters defeated', '$kills'),
    ('Treasure', '$treasure'),
    ('Turns', '$turns'),
  ];
  @override
  void reset() {
    stage = 1;
    score = turns = kills = treasure = 0;
    hp = 7;
    potions = attack = 1;
    finished = won = false;
    _loadFloor();
  }

  void _loadFloor() {
    monsters.clear();
    items.clear();
    keyFound = false;
    note = 'Find the key';
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final c = y * size + x, s = map[y][x];
        if (s == 'S') {
          player = c;
        }
        if (s == 'G' || s == 'B') {
          monsters.add(
            DungeonMonster(
              c,
              s == 'B'
                  ? 4
                  : stage == 1
                  ? 1
                  : 2,
              s == 'B'
                  ? 2
                  : stage == 1
                  ? 0
                  : 1,
            ),
          );
        }
        if (s == 'H' || s == 'C' || s == 'K' || s == 'E') {
          items[c] = s;
        }
      }
    }
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label.startsWith('Potion')) {
      if (potions > 0 && hp < 7) {
        potions--;
        hp = math.min(7, hp + 4);
        note = 'Healed';
        _enemyTurn();
      }
      return;
    }
    final cell = switch (label) {
      '↑' => player - size,
      '↓' => player + size,
      '←' => player - 1,
      '→' => player + 1,
      _ => -1,
    };
    move(cell);
  }

  @override
  void tap(Offset p) {
    final x = (p.dx / 100 * size).floor(), y = (p.dy / 100 * size).floor();
    if (x >= 0 && x < size && y >= 0 && y < size) {
      move(y * size + x);
    }
  }

  void move(int cell) {
    if (finished || !neighbors(player).contains(cell) || wall(cell)) {
      return;
    }
    final i = monsters.indexWhere((m) => m.cell == cell);
    if (i >= 0) {
      final m = monsters[i];
      m.hp -= attack;
      note = 'Hit!';
      if (m.hp <= 0) {
        monsters.removeAt(i);
        kills++;
        score += m.kind == 2 ? 150 : 50;
        note = 'Monster defeated';
        player = cell;
        _collectItem(cell);
      }
      _enemyTurn();
      return;
    }
    if (items[cell] == 'E') {
      if (!keyFound) {
        note = 'Door needs key';
        return;
      }
      score += 250;
      if (stage == 3) {
        finished = won = true;
        return;
      }
      stage++;
      hp = math.min(7, hp + 2);
      _loadFloor();
      return;
    }
    player = cell;
    note = '';
    _collectItem(cell);
    _enemyTurn();
  }

  void _collectItem(int cell) {
    if (items[cell] == 'E') {
      return;
    }
    final item = items.remove(cell);
    if (item == 'K') {
      keyFound = true;
      score += 60;
      note = 'Key acquired';
    }
    if (item == 'H') {
      potions++;
      note = 'Potion collected';
    }
    if (item == 'C') {
      treasure++;
      score += 100;
      attack = 2;
      note = 'Treasure & power +';
    }
  }

  void _enemyTurn() {
    turns++;
    for (final m in monsters) {
      if (distance(m.cell, player) == 1) {
        hp--;
        note = 'Monster hit you';
        if (hp <= 0) {
          hp = 0;
          finished = true;
          won = false;
          return;
        }
      } else if (distance(m.cell, player) <= 4) {
        final options = neighbors(m.cell)
            .where(
              (c) =>
                  !wall(c) &&
                  items[c] != 'E' &&
                  c != player &&
                  !monsters.any((o) => o.cell == c) &&
                  distance(c, player) < distance(m.cell, player),
            )
            .toList();
        if (options.isNotEmpty) {
          options.sort(
            (a, b) => distance(a, player).compareTo(distance(b, player)),
          );
          m.cell = options.first;
        }
      }
    }
  }

  Rect _cell(int c) =>
      PixelArt.cell(c ~/ size, c % size, size, size, inset: 0.3);
  @override
  List<BoardTarget> get semanticTargets => [
    for (final c in neighbors(player))
      if (!wall(c))
        BoardTarget(
          _cell(c),
          monsters.any((m) => m.cell == c)
              ? 'Battle monster'
              : items[c] == 'E'
              ? 'Exit'
              : 'Move to tile ${c ~/ size + 1}, ${c % size + 1}',
        ),
  ];
  @override
  void paint(Canvas c) {
    PixelArt.backdrop(c, environment);
    for (var i = 0; i < size * size; i++) {
      final r = _cell(i);
      if (wall(i)) {
        PixelArt.tile(c, r, const Color(0xFF535267));
      } else {
        PixelArt.rect(
          c,
          r,
          (i ~/ size + i % size).isEven
              ? const Color(0xFF28283D)
              : const Color(0xFF302F45),
        );
      }
      if (neighbors(player).contains(i) && !wall(i)) {
        c.drawRect(
          r.deflate(0.4),
          Paint()
            ..color = accent.withValues(alpha: 0.5)
            ..strokeWidth = 0.45
            ..style = PaintingStyle.stroke,
        );
      }
    }
    for (final e in items.entries) {
      final r = _cell(e.key).deflate(1.2), p = r.center;
      switch (e.value) {
        case 'E':
          PixelArt.tile(
            c,
            r,
            keyFound ? const Color(0xFF2BAF8F) : const Color(0xFF946445),
          );
          PixelArt.label(c, keyFound ? 'EXIT' : 'LOCK', p, size: 2.7);
          break;
        case 'K':
          c.drawCircle(
            p - const Offset(1.4, 1.4),
            1.8,
            Paint()
              ..color = accent
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.8,
          );
          c.drawLine(
            p,
            p + const Offset(3, 3),
            Paint()
              ..color = accent
              ..strokeWidth = 1.1,
          );
          break;
        case 'C':
          paintAdventureSprite(c, 'chest', r, fallback: accent);
          paintAdventureSprite(
            c,
            'coin',
            Rect.fromCenter(
              center: r.topRight - const Offset(0.8, -0.8),
              width: 3.4,
              height: 3.4,
            ),
            fallback: accent,
          );
          break;
        case 'H':
          paintAdventureSprite(c, 'potion', r, fallback: Colors.pinkAccent);
          break;
      }
    }
    for (final m in monsters) {
      final r = _cell(m.cell).deflate(0.7);
      paintAdventureSprite(
        c,
        ['goblin', 'skeleton', 'cyclop'][m.kind],
        r,
        fallback: Colors.green,
      );
      PixelArt.label(
        c,
        '${m.hp}',
        r.bottomRight - const Offset(1.5, 1.2),
        size: 2.5,
        color: Colors.redAccent,
      );
    }
    final p = _cell(player).center;
    PixelArt.orb(c, p, 4.4, const Color(0xFF67E8F9));
    PixelArt.rect(
      c,
      Rect.fromCenter(center: p - const Offset(0, 0.5), width: 3, height: 1.4),
      const Color(0xFF152437),
    );
    c.drawCircle(
      p,
      4.8,
      Paint()
        ..color = accent
        ..strokeWidth = 0.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  String save() => jsonEncode({
    'f': stage,
    'p': player,
    'hp': hp,
    'pt': potions,
    'a': attack,
    't': turns,
    'k': kills,
    'tr': treasure,
    's': score,
    'key': keyFound,
    'n': note,
    'm': monsters.map((v) => [v.cell, v.hp, v.kind]).toList(),
    'i': items.map((k, v) => MapEntry('$k', v)),
    'done': finished,
    'win': won,
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      final f = j['f'] as int,
          p = j['p'] as int,
          h = j['hp'] as int,
          pt = j['pt'] as int,
          a = j['a'] as int,
          t = j['t'] as int,
          k = j['k'] as int,
          tr = j['tr'] as int,
          s = j['s'] as int,
          key = j['key'] as bool,
          n = j['n'] as String,
          d = j['done'] as bool,
          w = j['win'] as bool;
      if (f < 1 ||
          f > 3 ||
          h < 0 ||
          h > 7 ||
          pt < 0 ||
          pt > 4 ||
          a < 1 ||
          a > 2 ||
          [t, k, tr, s].any((v) => v < 0)) {
        return false;
      }
      bool validCell(int c) =>
          c >= 0 && c < size * size && maps[f - 1][c ~/ size][c % size] != '#';
      final m = (j['m'] as List).map((v) {
            final l = v as List;
            return DungeonMonster(l[0] as int, l[1] as int, l[2] as int);
          }).toList(),
          i = (j['i'] as Map).map(
            (k, v) => MapEntry(int.parse(k as String), v as String),
          );
      if (!validCell(p) ||
          m.length > 3 ||
          m.any(
            (v) =>
                !validCell(v.cell) ||
                v.cell == p ||
                v.hp < 1 ||
                v.hp > 4 ||
                v.kind < 0 ||
                v.kind > 2,
          ) ||
          i.length > 4 ||
          i.entries.any(
            (v) => !validCell(v.key) || !['H', 'C', 'K', 'E'].contains(v.value),
          )) {
        return false;
      }
      stage = f;
      player = p;
      hp = h;
      potions = pt;
      attack = a;
      turns = t;
      kills = k;
      treasure = tr;
      score = s;
      keyFound = key;
      note = n;
      monsters
        ..clear()
        ..addAll(m);
      items
        ..clear()
        ..addAll(i);
      finished = d;
      won = w;
      return true;
    } catch (_) {
      return false;
    }
  }
}
