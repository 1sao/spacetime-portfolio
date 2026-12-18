import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../scene/pixel_art/pixel_text.dart';
import '../colors.dart';
import 'leader.dart';
import 'title_reveal.dart';

class LeaderPainter extends CustomPainter {
  LeaderPainter(this.leaders, this.reveals, {required this.devicePixelRatio})
    : super(
        repaint: Listenable.merge([
          leaders,
          for (final reveal in reveals) reveal.leader,
        ]),
      );

  final ValueListenable<List<Leader>?> leaders;
  final List<TitleReveal> reveals;
  final double devicePixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (index, leader) in (leaders.value ?? <Leader>[]).indexed) {
      final drawnFraction = reveals[index].leader.value;
      if (drawnFraction == 0) continue;
      final end = Offset.lerp(leader.dot, leader.corner, drawnFraction)!;
      _paintStairs(canvas, leader, end, devicePixelRatio: devicePixelRatio);
    }
  }

  static void _paintStairs(
    Canvas canvas,
    Leader leader,
    Offset end, {
    required double devicePixelRatio,
  }) {
    // As large as the titles' squares.
    final squareSize = PixelText.squareSizeOf(devicePixelRatio);
    // From the title, so that the stairs join its underline.
    final corner = leader.corner.translate(-squareSize / 2, -squareSize / 2);
    final stairs = ((leader.dot.dy - leader.corner.dy) / squareSize).round();
    final hidden = ((end.dy - leader.corner.dy) / squareSize).round();
    final toDot = -leader.lean.diagonal * squareSize;
    final dot = corner + toDot * stairs.toDouble();
    Squares(squareSize, [
      for (var stair = hidden; stair <= stairs; stair++)
        corner + toDot * stair.toDouble(),
      for (var i = 0; i < 9; i++)
        dot.translate((i % 3 - 1) * squareSize, (i ~/ 3 - 1) * squareSize),
    ]).draw(canvas, SiteColors.signalAmber);
  }

  @override
  bool shouldRepaint(LeaderPainter oldDelegate) =>
      oldDelegate.leaders != leaders ||
      oldDelegate.reveals != reveals ||
      oldDelegate.devicePixelRatio != devicePixelRatio;

  // By default, a painter takes every press from the sky under it.
  @override
  bool hitTest(Offset position) => false;
}
