import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// A line from a body to the corner of its title. It runs up at 45°, away
/// from the body's center.
class Leader {
  /// Ends on the pixel row [row].
  Leader.upTo(double row, {required this.bodyBox, required this.lean})
    : corner = bodyBox.center + lean.diagonal * (bodyBox.center.dy - row);

  /// Ends [rise] pixels higher than its dot.
  Leader.risingBy(
    double rise, {
    required Rect bodyBox,
    required LeaderLean lean,
  }) : this.upTo(
         _startPoint(bodyBox, lean).dy - rise,
         bodyBox: bodyBox,
         lean: lean,
       );

  /// The box on the screen around the body's sphere.
  final Rect bodyBox;

  final LeaderLean lean;

  /// Where the line reaches the title.
  final Offset corner;

  /// Where the line starts, a little out from the body.
  Offset get dot => _startPoint(bodyBox, lean);

  static Offset _startPoint(Rect bodyBox, LeaderLean lean) =>
      bodyBox.center +
      lean.diagonal * ((bodyBox.width / 2 + _dotGap) * math.sqrt1_2);

  static const _dotGap = 12.0;
}

/// The side of its body that a leader goes to.
enum LeaderLean {
  left(Offset(-1, -1)),
  right(Offset(1, -1));

  const LeaderLean(this.diagonal);

  /// The leader's direction.
  final Offset diagonal;
}
