import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A soft ellipse of light, which fades out at twice its radii.
class SoftLight {
  SoftLight(this._radii, Color color, {BlendMode blendMode = .srcOver})
    : _paint = Paint()
        ..blendMode = blendMode
        ..shader = RadialGradient(
          colors: [
            for (var stop = 0; stop < _stopCount; stop++)
              color.withValues(
                alpha: color.a * _strengthAt(_reach * stop / (_stopCount - 1)),
              ),
          ],
        ).createShader(_unitCircle);

  final Size _radii;
  final Paint _paint;

  static const _reach = 2.0;
  static const _stopCount = 9;
  static final _unitCircle = Rect.fromCircle(center: .zero, radius: _reach);

  // Fade along a bell curve. With a straight fade, the light has a visible
  // tip and edge.
  static double _strengthAt(double distance) =>
      distance < _reach ? math.exp(-distance * distance) : 0;

  void paint(Canvas canvas, Offset center, {double opacity = 1}) {
    _paint.color = .fromRGBO(0, 0, 0, opacity);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(_radii.width, _radii.height)
      ..drawOval(_unitCircle, _paint)
      ..restore();
  }
}
