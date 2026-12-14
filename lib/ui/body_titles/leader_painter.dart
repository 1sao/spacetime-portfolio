import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../scene/pixel_art/pixel_text.dart';
import '../colors.dart';
import 'leader.dart';
import 'title_reveal.dart';

class LeaderPainter extends CustomPainter {
  LeaderPainter(this.leaders, this.reveals, {this.isPixelArt = false})
    : super(
        repaint: Listenable.merge([
          leaders,
          for (final reveal in reveals) reveal.leader,
        ]),
      );

  final ValueListenable<List<Leader>?> leaders;
  final List<TitleReveal> reveals;
  final bool isPixelArt;

  static const strokeWidth = 1.5;
  static const _dotRadius = 2.4;

  static final _paint = Paint()
    ..color = SiteColors.signalAmber
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (index, leader) in (leaders.value ?? <Leader>[]).indexed) {
      final drawnFraction = reveals[index].leader.value;
      if (drawnFraction == 0) continue;
      final end = Offset.lerp(leader.dot, leader.corner, drawnFraction)!;
      if (isPixelArt) {
        _paintStairs(canvas, leader, end);
        continue;
      }
      canvas
        ..drawCircle(leader.dot, _dotRadius, _paint)
        ..drawLine(leader.dot, end, _paint);
    }
  }

  static void _paintStairs(Canvas canvas, Leader leader, Offset end) {
    const pixel = PixelText.pixelSize;
    // From the title, so that the stairs join its underline.
    final corner = leader.corner.translate(-pixel / 2, -pixel / 2);
    final stairs = ((leader.dot.dy - leader.corner.dy) / pixel).round();
    final hidden = ((end.dy - leader.corner.dy) / pixel).round();
    final toDot = -leader.lean.diagonal * pixel;
    final dot = corner + toDot * stairs.toDouble();
    Squares([
      for (var stair = hidden; stair <= stairs; stair++)
        corner + toDot * stair.toDouble(),
      for (var i = 0; i < 9; i++)
        dot.translate((i % 3 - 1) * pixel, (i ~/ 3 - 1) * pixel),
    ]).draw(canvas, SiteColors.signalAmber);
  }

  @override
  bool shouldRepaint(LeaderPainter oldDelegate) =>
      oldDelegate.leaders != leaders ||
      oldDelegate.reveals != reveals ||
      oldDelegate.isPixelArt != isPixelArt;

  // By default, a painter takes every press from the sky under it.
  @override
  bool hitTest(Offset position) => false;
}
