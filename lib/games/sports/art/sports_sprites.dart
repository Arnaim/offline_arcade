import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// Kenney Sports Pack, CC0 1.0. See docs/asset-provenance.md.
const _raw = <String, (int, int, String)>{
  'bowling': (
    18,
    18,
    'AAAAAAAAAAAAAAAAAAAAAAAAAAAbRoNfHUaFnxtHhb8bR4W/G0eFvxtHhb8dRoWfG0aDXwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGEWBPx1Jhe8dSYf/HUmH/x1Jh/8dSYf/HUmH/x1Jh/8dSYf/HUmH/x1Jhe8YRYE/AAAAAAAAAAAAAAAAAAAAAAAAAAAYRYE/HUmH/x1Jh/8fTpH/JVuo/ydfr/8nX6//J1+v/ydfr/8lW6j/H06R/x1Jh/8dSYf/GEWBPwAAAAAAAAAAAAAAABZGgi8dSYXvHUmH/yRZpf8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/yRZpf8dSYf/HUmF7xZGgi8AAAAAAAAAABtJhc8dSYf/IlSb/ytnvf8rZ73/K2e9/ytnvf8rZ73/KmW5/ydfr/8qZbn/K2e9/ytnvf8iVJv/HUmH/xtHhb8AAAAAG0aDXx1Jh/8eTI3/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/JFml/x1Jh/8kWaX/K2e9/ytnvf8rZ73/IFCU/x1Jh/8bRoNfHEeFrx1Jh/8lW6j/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/KWO2/yRYov8nX6//JFii/yljtv8rZ73/KWO2/x1Jh/8cR4WvHUmF7x1Jh/8pY7b/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/IlSb/yRZpf8kWaX/HUmH/yRZpf8rZ73/K2e9/x5Mjf8dSYXvHUmH/x1Jh/8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8oYbL/HUmH/x5Mjf8pY7b/JFii/yhhsv8rZ73/K2e9/yBQlP8dSYf/HUmH/x1Jh/8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/J1+v/yljtv8rZ73/K2e9/ytnvf8rZ73/K2e9/yBQlP8dSYf/HUmF7x1Jh/8pY7b/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/x5Mjf8dSYXvHEeFrx1Jh/8lW6j/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/KWO2/x1Jh/8cR4WvG0aDXx1Jh/8fTpH/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/IVKX/x1Jh/8bRoNfAAAAABtJhc8dSYf/JFml/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8lW6j/HUmH/xtJhc8AAAAAAAAAABlCex8dSYXvHUmH/yRYov8rZ73/K2e9/ytnvf8rZ73/K2e9/ytnvf8rZ73/K2e9/yRYov8dSYf/HUmF7xlCex8AAAAAAAAAAAAAAAAWRoIvHUeE3x1Jh/8hUpf/J1+v/ytnvf8rZ73/K2e9/ytnvf8nX6//IVKX/x1Jh/8dR4TfFkaCLwAAAAAAAAAAAAAAAAAAAAAAAAAAADN3DxtJhc8dSYf/HUmH/x1Jh/8dSYf/HUmH/x1Jh/8dSYf/HUmH/xtJhc8AM3cPAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAcRYVvG0mFzx1Jh/8dSYf/HUmH/x1Jh/8bSYXPHEWFbwAAAAAAAAAAAAAAAAAAAAAAAAAA',
  ),
  'golf': (
    8,
    8,
    'AAAAAMnJ5C/Iy+efyczlv8nM5b/Iy+efycnkLwAAAADJyeQvys3n78vO6f/Lzun/y87p/8vO6f/KzefvycnkL8nM6K/Lzun/2Nru/+7v+P/u7/j/2Nru/8vO6f/JzOivy87p/8vO6f/19fr////////////19fr/y87p/8vO6f/Lzun/y87p//j4/P////////////j4/P/Lzun/y87p/8nM5b/Lzun/4ePy//v7/f/7+/3/4ePy/8vO6f/JzOfPycnkL8rN5+/Lzun/y87p/8vO6f/Lzun/y87p/8jL5U8AAAAAxcXmH8nM58/Lzun/y87p/8jL5d/Iy+VPAAAAAA==',
  ),
  'soccer': (
    18,
    18,
    'AAAAAAAAAAAAAAAAAAAAAAAAAADJyclfysrKn8nJyb/Jycm/ycnJv8nJyb/JycmPyMjITwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAysrKP8vLy+/MzMz/zMzM/8zMzP/MzMz/zMzM/8zMzP/MzMz/zMzM/8rKys/Kyso/AAAAAAAAAAAAAAAAAAAAAAAAAADKyso/zMzM/8zMzP/S0tL/6Ojo//Ly8v+uzt//lbzQ/5W80P+evs//vsjN/8zMzP/MzMz/ysrKPwAAAAAAAAAAAAAAAMnJyS/Ly8vvzMzM/+Li4v/////////////////Q5O7/g7fS/4O30v+Dt9L/g7fS/7fK1P/MzMz/y8vL78nJyS8AAAAAAAAAAMrKys/MzMz/39/f////////////////////////////7/b5/8jf6/+iyd3/2Ojw///////f39//zMzM/8nJyb8AAAAAycnJX8zMzP/S0tL/////////////////////////////////////////////////////////////////0tLS/8zMzP/Jyclfy8vLr8zMzP/r6+v/2Ojw/4O30v+Dt9L/qc3g////////////////////////////////////////////6+vr/8zMzP/Ly8uvy8vL78zMzP/4+Pj/wdvo/4O30v+Dt9L/g7fS////////////////////////////7/b5////////////+Pj4/8zMzP/Ly8vvzMzM/8zMzP//////sdLi/4O30v+Dt9L/irvU/+/2+f/////////////////I3+v/g7fS/7HS4v/3+vz//////8zMzP/MzMz/zMzM/8zMzP//////0OTu/4O30v+axNr/5/H2/////////////////7nW5f+Dt9L/g7fS/4O30v/Q5O7//////8zMzP/MzMz/y8vL78zMzP/4+Pj//////9jo8P/3+vz//////////////////////7nW5f+Dt9L/g7fS/4O30v/3+vz/+Pj4/8zMzP/Ly8vvy8vLr8zMzP/r6+v//////////////////////////////////////8jf6/+Dt9L/g7fS/5rE2v//////6+vr/8zMzP/Ly8uvycnJX8zMzP/V1dX///////////////////////////////////////f6/P/g7fP/4O3z/+/2+f//////1dXV/8zMzP/Jyclfu7u7D8vLy+/MzMz/6Ojo///////Y6PD/0OTu//f6/P/////////////////////////////////o6Oj/zMzM/8rKys8AAAAAAAAAAMrKyj/MzMz/zMzM/8zZ4P+Dt9L/g7fS/4O30v+x0uL//////////////////////+Xl5f/MzMz/y8vL78XFxR8AAAAAAAAAAAAAAADJyclfy8vL78zMzP++yM3/kLrQ/4O30v+Dt9L/9/r8///////y8vL/29vb/8zMzP/KysrfycnJLwAAAAAAAAAAAAAAAAAAAAAAAAAAycnJL8vLy+/MzMz/zMzM/8zMzP/MzMz/zMzM/8zMzP/MzMz/zMzM/8rKys+7u7sPAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADKyspvysrKz8zMzP/MzMz/zMzM/8zMzP/KysrPysrKbwAAAAAAAAAAAAAAAAAAAAAAAAAA',
  ),
};
final _pictures = <String, ui.Picture>{};
ui.Picture _picture(String name) => _pictures.putIfAbsent(name, () {
  final (w, h, encoded) = _raw[name]!;
  final rgba = base64Decode(encoded);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..isAntiAlias = false;
  for (var y = 0; y < h; y++) {
    var x = 0;
    while (x < w) {
      final i = (y * w + x) * 4;
      var end = x + 1;
      while (end < w) {
        final j = (y * w + end) * 4;
        if (rgba[i] != rgba[j] ||
            rgba[i + 1] != rgba[j + 1] ||
            rgba[i + 2] != rgba[j + 2] ||
            rgba[i + 3] != rgba[j + 3]) {
          break;
        }
        end++;
      }
      if (rgba[i + 3] > 0) {
        paint.color = Color.fromARGB(
          rgba[i + 3],
          rgba[i],
          rgba[i + 1],
          rgba[i + 2],
        );
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), (end - x).toDouble(), 1),
          paint,
        );
      }
      x = end;
    }
  }
  return recorder.endRecording();
});

void paintSportsSprite(Canvas c, String name, Rect bounds, Color fallback) {
  final raw = _raw[name];
  if (raw == null) {
    c.drawCircle(
      bounds.center,
      bounds.shortestSide / 2,
      Paint()..color = fallback,
    );
    return;
  }
  c.save();
  c.translate(bounds.left, bounds.top);
  c.scale(bounds.width / raw.$1, bounds.height / raw.$2);
  c.drawPicture(_picture(name));
  c.restore();
}
