import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../models/game_definition.dart';
import 'game_registry_color.dart';

/// Original pixel artwork drawn locally; no images, fonts or network needed.
class ArcadeMark extends StatelessWidget {
  const ArcadeMark({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: const CustomPaint(painter: _MarkPainter()),
      );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    void block(double x, double y, double w, double h, Color color) {
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
    }

    block(1, 1, 22, 22, AppColors.cabinet);
    block(2, 2, 20, 20, AppColors.midnight);
    block(7, 3, 2, 3, AppColors.pink);
    block(15, 3, 2, 3, AppColors.pink);
    block(4, 6, 16, 12, AppColors.gold);
    block(6, 18, 12, 3, AppColors.gold);
    block(6, 8, 12, 6, AppColors.midnight);
    block(8, 10, 2, 2, AppColors.cyan);
    block(14, 10, 2, 2, AppColors.cyan);
    block(10, 16, 4, 1, AppColors.midnight);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) => false;
}

const _sprites = <List<String>>[
  ['0001100','0011000','0110000','1111110','0001100','0011000','0110000'],
  ['1100011','1100011','0000000','0011100','0011100','1100011','1100011'],
  ['0010000','0110110','0010001','0010010','0010100','1110111','0000000'],
  ['0011100','0111110','1111111','1110111','0111110','0011100','0001000'],
  ['1100011','1100011','0000000','0011100','0010100','0011100','0000000'],
  ['1100000','1100000','0100000','0111110','0000010','0000011','0000011'],
  ['0010000','0010111','1110000','0010111','0010000','0000111','0000000'],
  ['1100000','1100110','0000110','0000000','0011100','0010100','0011100'],
  ['1110111','1010101','1110111','0000000','1110111','1010101','1110111'],
  ['0011100','0001000','0111110','1101011','1100111','1100011','0111110'],
  ['1110000','1010111','1110101','0011101','0000001','0111111','0100000'],
  ['1110110','1110110','1110000','0001110','1101110','1101110','0000000'],
  ['1111111','1010101','0001000','0000000','0001000','0000000','0111110'],
  ['0010000','0011100','0011000','0010000','0010000','0010000','1111100'],
  ['0100010','1110111','1010101','1010101','1010101','1110111','0000000'],
  ['0110110','1111111','0110110','0001100','0011110','0011110','0001100'],
  ['1110111','1010101','1110111','0000000','1110111','1010101','1110111'],
  ['1111111','1000001','1011101','1010001','1010111','1000001','1110111'],
  ['0011100','0011100','0000000','0111110','0111110','1111111','1111111'],
  ['1111111','1010101','1111111','1000001','1111111','1010101','1111111'],
  ['0011100','0111110','1111111','1101011','0101010','0010100','0001000'],
  ['0111100','0100100','0111100','0010010','0011110','0010010','0011110'],
  ['1111111','1010101','1111111','1010101','1111111','1010101','1111111'],
  ['1100011','1100011','0011100','0011100','0011100','1100011','1100011'],
  ['1110111','1010101','1110111','0001000','1110111','1010101','1110111'],
  ['1000010','1100010','0101010','0111010','0010110','0010011','0010001'],
  ['0001000','0011100','0111110','0011100','0011100','0111110','1111111'],
  ['1100110','1100110','0011000','0011000','1100110','1100110','0011000'],
  ['1010101','0101010','1111111','0101010','1111111','1010101','0101010'],
  ['0111100','0100100','0111100','0010110','0010010','0011110','0000000'],
  ['0110110','1111111','1111111','0111110','0011100','0001000','0000000'],
  ['0111100','0100100','0111100','0100100','0111100','0010010','0011110'],
  ['1110111','1010101','1010101','1110111','1010101','1010101','1110111'],
  ['0111110','0000000','0001000','0001000','0000000','0000000','0111110'],
  ['0011100','0111110','0000000','0001000','0000000','0111110','0011100'],
  ['0011000','0011000','0111100','1011010','0011000','0100100','1000010'],
  ['0010000','0111000','1111100','0010000','0000000','1111111','1111111'],
  ['1010101','1111111','0111110','0111110','0011100','0011100','1111111'],
  ['0001000','0011100','0111110','1101011','1111111','0011100','0001000'],
  ['1000100','1100110','1010101','1000100','1100110','1100110','0000000'],
  ['0011100','0111110','1101011','1111111','1111111','0111110','0011100'],
  ['0011000','0011100','0011110','0010000','0010000','0010000','1111100'],
  ['0011100','0100010','1011101','1010101','1011101','0100010','0011100'],
  ['1111111','1000001','1000001','1011101','1010101','0011100','0000000'],
];

class GameSprite extends StatelessWidget {
  const GameSprite({super.key, required this.game, required this.color, this.size = 38});
  final GameDefinition game;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final index = gameIndex(game);
    if (index < 0 || index >= _sprites.length) {
      return Icon(game.icon, color: color, size: size);
    }
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _SpritePainter(_sprites[index], color)),
    );
  }
}

class _SpritePainter extends CustomPainter {
  const _SpritePainter(this.rows, this.color);
  final List<String> rows;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pixel = size.shortestSide / 9;
    final paint = Paint()..color = color;
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        if (rows[y][x] == '1') {
          canvas.drawRect(Rect.fromLTWH((x + 1) * pixel, (y + 1) * pixel,
              pixel, pixel), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SpritePainter oldDelegate) =>
      oldDelegate.rows != rows || oldDelegate.color != color;
}
