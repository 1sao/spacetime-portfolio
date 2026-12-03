import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'leader.dart';

/// Takes the hovers and clicks on a body.
class BodyHitCircle extends StatelessWidget {
  const BodyHitCircle({
    super.key,
    required this.leaders,
    required this.index,
    required this.onHover,
    required this.onTap,
  });

  final ValueListenable<List<Leader>?> leaders;

  /// The body's place in [leaders].
  final int index;

  final ValueChanged<bool> onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ClipOval(
    clipper: _BodyClipper(leaders, index),
    // There is nothing to clip but the hit test.
    clipBehavior: Clip.none,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
      ),
    ),
  );
}

class _BodyClipper extends CustomClipper<Rect> {
  const _BodyClipper(this.leaders, this.index) : super(reclip: leaders);

  final ValueListenable<List<Leader>?> leaders;
  final int index;

  static const _margin = 10.0;
  static const _minRadius = 22.0;

  @override
  Rect getClip(Size size) => switch (leaders.value?[index].bodyBox) {
    final box? => Rect.fromCircle(
      center: box.center,
      radius: math.max(box.width / 2 + _margin, _minRadius),
    ),
    null => Rect.zero,
  };

  @override
  bool shouldReclip(_BodyClipper oldClipper) =>
      oldClipper.leaders != leaders || oldClipper.index != index;
}
