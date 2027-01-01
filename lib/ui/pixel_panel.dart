import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'spacing.dart';

/// Draws a reading panel in pixel art: a surface inside a rim and an outline,
/// each one [SiteSpacing.pixel] wide.
class PixelPanelPainter extends CustomPainter {
  const PixelPanelPainter();

  static const borderWidth = 2 * SiteSpacing.pixel;

  @override
  void paint(Canvas canvas, Size size) {
    const pixel = SiteSpacing.pixel;
    final panel = Offset.zero & size;
    canvas
      ..drawWithoutCorners(panel, SiteColors.panelOutline)
      ..drawWithoutCorners(panel.deflate(pixel), SiteColors.panelRim)
      ..drawRect(panel.deflate(borderWidth), SiteColors.panel.hardEdgedFill);
  }

  @override
  bool shouldRepaint(PixelPanelPainter oldDelegate) => false;
}

extension PixelArtCanvas on Canvas {
  /// Draws [rect] without the [SiteSpacing.pixel] at each corner.
  void drawWithoutCorners(Rect rect, Color color) {
    const horizontal = EdgeInsets.symmetric(horizontal: SiteSpacing.pixel);
    const vertical = EdgeInsets.symmetric(vertical: SiteSpacing.pixel);
    this
      ..drawRect(horizontal.deflateRect(rect), color.hardEdgedFill)
      ..drawRect(vertical.deflateRect(rect), color.hardEdgedFill);
  }
}

extension PixelArtColor on Color {
  Paint get hardEdgedFill => Paint()
    ..color = this
    ..isAntiAlias = false;
}
