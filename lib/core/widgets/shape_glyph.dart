import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Simple geometric shapes used across games (Odd One Out, Pattern, ...).
enum GlyphShape { circle, square, triangle, diamond, star }

/// Paints a single geometric glyph. Used by several games so shape rendering
/// stays consistent and dependency-free.
class ShapeGlyph extends StatelessWidget {
  const ShapeGlyph({
    super.key,
    required this.shape,
    required this.color,
    this.rotationDeg = 0,
    this.scale = 1,
    this.opacity = 1,
    this.split = false,
  });

  final GlyphShape shape;
  final Color color;

  /// Clockwise rotation in degrees.
  final double rotationDeg;

  /// Relative size, 0..~1.6.
  final double scale;

  /// Fill strength, 0..1 (used by "shade" differences).
  final double opacity;

  /// Two-tone split pattern (top half lighter).
  final bool split;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ShapePainter(
        shape: shape,
        color: color,
        rotationDeg: rotationDeg,
        scale: scale,
        opacity: opacity,
        split: split,
      ),
    );
  }
}

class _ShapePainter extends CustomPainter {
  _ShapePainter({
    required this.shape,
    required this.color,
    required this.rotationDeg,
    required this.scale,
    required this.opacity,
    required this.split,
  });

  final GlyphShape shape;
  final Color color;
  final double rotationDeg;
  final double scale;
  final double opacity;
  final bool split;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * scale;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );

    final fill = color.withValues(alpha: opacity);
    final lighter = Color.lerp(fill, Colors.white, 0.45)!;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(rotationDeg * math.pi / 180);
    canvas.translate(-size.width / 2, -size.height / 2);

    final path = _pathFor(shape, rect);
    canvas.drawPath(path, Paint()..color = fill);

    if (split) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(
        rect.left,
        rect.top,
        rect.width,
        rect.height / 2,
      ));
      canvas.drawPath(path, Paint()..color = lighter);
      canvas.restore();
    }

    canvas.restore();
  }

  Path _pathFor(GlyphShape shape, Rect rect) {
    final c = rect.center;
    final r = rect.width / 2;
    switch (shape) {
      case GlyphShape.circle:
        return Path()..addOval(rect);
      case GlyphShape.square:
        return Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)));
      case GlyphShape.triangle:
        return Path()
          ..moveTo(c.dx, rect.top)
          ..lineTo(rect.right, rect.bottom)
          ..lineTo(rect.left, rect.bottom)
          ..close();
      case GlyphShape.diamond:
        return Path()
          ..moveTo(c.dx, rect.top)
          ..lineTo(rect.right, c.dy)
          ..lineTo(c.dx, rect.bottom)
          ..lineTo(rect.left, c.dy)
          ..close();
      case GlyphShape.star:
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final angle = -math.pi / 2 + i * math.pi / 5;
          final radius = i.isEven ? r : r * 0.45;
          final x = c.dx + math.cos(angle) * radius;
          final y = c.dy + math.sin(angle) * radius;
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
        return path;
    }
  }

  @override
  bool shouldRepaint(_ShapePainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.color != color ||
      oldDelegate.rotationDeg != rotationDeg ||
      oldDelegate.scale != scale ||
      oldDelegate.opacity != opacity ||
      oldDelegate.split != split;
}