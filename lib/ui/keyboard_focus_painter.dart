import 'package:material_ui/material_ui.dart';

import 'colors.dart';

/// The outline around a link that has the keyboard's focus.
class KeyboardFocusPainter extends CustomPainter {
  const KeyboardFocusPainter({required this.borderRadius});

  final BorderRadius borderRadius;

  static const _gap = 3.0;
  static const _strokeWidth = 2.0;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    borderRadius.toRRect((Offset.zero & size).inflate(_gap + _strokeWidth / 2)),
    Paint()
      ..color = SiteColors.signalAmber
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth,
  );

  @override
  bool shouldRepaint(KeyboardFocusPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius;
}
