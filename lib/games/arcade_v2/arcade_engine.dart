import 'dart:math' as math;
import 'package:flutter/material.dart';

/// All game coordinates use a square 100 x 100 logical playfield.
/// Engines are independent of widgets and receive time from the screen.
class BoardTarget {
  const BoardTarget(this.rect,this.label,{this.longPress=false,this.selected=false});
  final Rect rect;
  final String label;
  final bool longPress,selected;
}

abstract class ArcadeEngine {
  String get id;
  String get title;
  String get instruction;
  String get environment;
  Color get accent;
  int score = 0;
  int stage = 1;
  bool finished = false;
  bool won = false;
  bool get realtime => false;
  String? get resultTitle => null;
  bool? get recordedWin => won;
  List<(String,String)> get resultStats => const [];
  String get status => 'Stage $stage';
  List<String> get controls => const [];
  List<String> get holdControls => const [];
  void commandDown(String label) => command(label);
  void commandUp(String label) {}
  List<BoardTarget> get semanticTargets => const [];
  void reset();
  void tick(double seconds) {}
  void tap(Offset p) {}
  void drag(Offset from, Offset to) => tap(to);
  void pointer(Offset p) {}
  void beginDrag(Offset p) {}
  void cancelDrag() {}
  void longPress(Offset p) {}
  void command(String label) {}
  int? takeTone() => null;
  void paint(Canvas canvas);
  String? save() => null;
  bool restore(String data) => false;
}

const arcadeColorNames = ['Red','Green','Blue','Gold','Purple','Pink'];
const arcadeColorMarks = ['R','G','B','Y','V','P'];
const arcadePalette = <Color>[
  Color(0xFFFF626C), Color(0xFF49DCA2), Color(0xFF61A8FF),
  Color(0xFFFFCB59), Color(0xFFBA8BFF), Color(0xFFF084C8),
];

/// Original pixel-style vector artwork. No external assets or fonts.
abstract final class PixelArt {
  static void rect(Canvas c, Rect r, Color color) =>
      c.drawRect(r, Paint()..color = color);

  static void tile(Canvas c, Rect r, Color color, {bool selected = false}) {
    rect(c, r, const Color(0xFF080C18));
    final inner = r.deflate(0.35);
    if (inner.isEmpty) return;
    rect(c, inner, color);
    if (inner.width > 3 && inner.height > 3) {
      final shine = Color.lerp(color, Colors.white, 0.13)!;
      final shadow = Color.lerp(color, Colors.black, 0.12)!;
      rect(c, Rect.fromLTWH(inner.left+inner.width*0.22,inner.top+inner.height*0.26,inner.width*0.16,inner.height*0.16), shine);
      rect(c, Rect.fromLTWH(inner.right-inner.width*0.28,inner.bottom-inner.height*0.32,inner.width*0.13,inner.height*0.13), shadow);
    }
    final edge = math.min(inner.width, inner.height) * 0.14;
    rect(c, Rect.fromLTWH(inner.left, inner.top, inner.width, edge),
        Color.lerp(color, Colors.white, 0.35)!);
    rect(c, Rect.fromLTWH(inner.left, inner.top, edge, inner.height),
        Color.lerp(color, Colors.white, 0.18)!);
    rect(c, Rect.fromLTWH(inner.left, inner.bottom - edge, inner.width, edge),
        Color.lerp(color, Colors.black, 0.45)!);
    if (selected) {
      c.drawRect(inner.deflate(0.35), Paint()..color = Colors.white
        ..style = PaintingStyle.stroke..strokeWidth = 0.65);
    }
  }

  static void label(Canvas c, String text, Offset center, {double size = 4,
      Color color = Colors.white}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontSize: size,
          fontWeight: FontWeight.w800, color: color, height: 1)),
      textDirection: TextDirection.ltr, maxLines: 1,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
    tp.dispose();
  }

  static void backdrop(Canvas c, String environment) {
    final base = switch (environment) {
      'jungle' => const Color(0xFF102D29),
      'dungeon' => const Color(0xFF221D31),
      'lab' => const Color(0xFF172D39),
      'city' => const Color(0xFF30213D),
      'mine' => const Color(0xFF292D35),
      _ => const Color(0xFF10152B),
    };
    rect(c, const Rect.fromLTWH(0, 0, 100, 100), base);
    if (environment == 'city') {
      for (var i = 0; i < 11; i++) {
        final h = 13.0 + (i * 17 % 24);
        rect(c, Rect.fromLTWH(i * 10.0, 100 - h, 8, h), const Color(0xFF151A32));
        for (var y = 102 - h; y < 96; y += 5) {
          rect(c, Rect.fromLTWH(i * 10.0 + 2, y, 2, 2), const Color(0xFF7E5875));
        }
      }
    } else if (environment == 'space') {
      final planet = Paint()..color=const Color(0xFF24365C)..isAntiAlias=false;
      c.drawCircle(const Offset(78,28),19,planet);
      rect(c,const Rect.fromLTWH(65,17,22,3),const Color(0xFF354F79));
      rect(c,const Rect.fromLTWH(60,29,32,3),const Color(0xFF30456D));
      for (var i = 0; i < 55; i++) {
        rect(c, Rect.fromLTWH((i * 29 % 97).toDouble(), (i * 37 % 97).toDouble(),
          i % 5 == 0 ? 0.8 : 0.35, i % 5 == 0 ? 0.8 : 0.35),
          i % 5 == 0 ? const Color(0xFF8FC9EB) : const Color(0xFF414D70));
      }
    } else {
      for (var x = 0; x < 100; x += 10) {
        for (var y = 0; y < 100; y += 10) {
          if ((x + y) % 20 == 0) {
            rect(c, Rect.fromLTWH(x.toDouble(), y.toDouble(), 10, 10),
                Colors.white.withValues(alpha: 0.025));
          }
        }
      }
    }
  }

  static void orb(Canvas c, Offset center, double radius, Color color) {
    c.drawCircle(center, radius, Paint()..color = const Color(0xFF080C18));
    c.drawCircle(center, radius * 0.88, Paint()..color = color);
    c.drawCircle(center - Offset(radius * 0.26, radius * 0.28), radius * 0.24,
        Paint()..color = Colors.white.withValues(alpha: 0.65));
  }

  static Rect cell(int row, int col, int rows, int cols,
      {double inset = 0, double area = 100, double top = 0}) =>
    Rect.fromLTWH(col * area / cols + inset, top + row * area / rows + inset,
        area / cols - inset * 2, area / rows - inset * 2);
}
