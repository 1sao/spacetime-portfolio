import 'package:material_ui/material_ui.dart';

import '../../../colors.dart';
import '../../../pixel_panel.dart';
import '../../../spacing.dart';
import '../../portrait.dart';

/// Draws the frame of a speech box that grows out from behind the portrait's
/// diamond. The diamond's center is in the middle of the box's left edge.
class SpeechBoxPainter extends CustomPainter {
  SpeechBoxPainter({required this.growth, required this.diamondRadius})
    : super(repaint: growth);

  /// From 0, where the box is closed, to 1.
  final Animation<double> growth;
  final double diamondRadius;

  /// How far the outline reaches out of the box.
  static const outlineWidth = SiteSpacing.pixel;

  static const _background = LinearGradient(
    begin: .topCenter,
    end: .bottomCenter,
    colors: [Color(0xFF1A1326), Color(0xFF2F2242)],
  );

  @override
  void paint(Canvas canvas, Size size) {
    const pixel = SiteSpacing.pixel;
    final width = (growth.value * size.width / pixel).round() * pixel;
    if (width <= 2 * pixel) return;
    final box = Offset.zero & Size(width, size.height);
    final inside = box.deflate(pixel);
    canvas
      ..drawWithoutCorners(box.inflate(outlineWidth), SiteColors.panelOutline)
      ..drawWithoutCorners(box, SiteColors.softCream)
      ..save()
      ..clipRect(inside, doAntiAlias: false)
      ..drawRect(
        inside,
        Paint()
          ..isAntiAlias = false
          ..shader = _background.createShader(inside),
      )
      ..drawPath(
        Portrait.diamondPathIn(
          .fromCircle(
            center: size.centerLeft(.zero),
            radius: diamondRadius + 2 * pixel,
          ),
        ),
        Paint()..color = SiteColors.panelOutline,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(SpeechBoxPainter oldDelegate) =>
      growth != oldDelegate.growth ||
      diamondRadius != oldDelegate.diamondRadius;
}
