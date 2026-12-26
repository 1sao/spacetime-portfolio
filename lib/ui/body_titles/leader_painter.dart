import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../colors.dart';
import 'leader.dart';
import 'title_reveal.dart';

class LeaderPainter extends CustomPainter {
  LeaderPainter(this.leaders, this.reveals)
    : super(
        repaint: Listenable.merge([
          leaders,
          for (final reveal in reveals) reveal.leader,
        ]),
      );

  final ValueListenable<List<Leader>?> leaders;
  final List<TitleReveal> reveals;

  static const strokeWidth = 1.5;
  static const _dotSize = 8.0;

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
      canvas
        ..drawRect(
          .fromCenter(center: leader.dot, width: _dotSize, height: _dotSize),
          _paint,
        )
        ..drawLine(leader.dot, end, _paint);
    }
  }

  @override
  bool shouldRepaint(LeaderPainter oldDelegate) =>
      oldDelegate.leaders != leaders || oldDelegate.reveals != reveals;

  // By default, a painter takes every press from the sky under it.
  @override
  bool hitTest(Offset position) => false;
}
