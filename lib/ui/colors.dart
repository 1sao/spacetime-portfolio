import 'package:material_ui/material_ui.dart';

import '../scene/pixel_art/sky/sky_look.dart';

/// The site's colors.
abstract final class SiteColors {
  /// The page and the scene's background.
  static const deepSpace = Color(0xFF05060A);

  /// Panels to read on: the reading screen and phone cards.
  static final panel = Color.lerp(panelRim, _darkestCloud.muted, 0.35)!;

  /// The inner border of a [panel].
  static final panelRim = emptySkyColor.muted;

  /// The outer border of a [panel].
  static final panelOutline = Color.lerp(panelRim, _black, 0.55)!;

  static final _darkestCloud = skyRamps.warm.artColors[1];
  static const _black = Color(0xFF000000);

  /// The divider between sections on the reading screen.
  static const dividerLine = Color(0xFF3D372E);

  /// The selected row of a list, as on the license page.
  static const selectedRow = Color(0xFF2D2922);

  /// The background of a competency in the CV.
  static const competencyTag = Color(0xFF28222C);

  /// Unlit ticks of a scale. Too dark for text.
  static const scaleTick = Color(0xFF4A4236);

  /// Names, headings, the first line of each section and hovered titles.
  static const lampWhite = Color(0xFFF4EAD4);

  /// Body text.
  static const readingCream = Color(0xFFE3D8C0);

  /// The descriptors under the body titles.
  static const softCream = Color(0xFFCFC4AB);

  /// List labels and entry details.
  static const dialGray = Color(0xFFA99D84);

  /// The drag hint and the notes under app demos: the lowest text tone.
  static const fadedPrint = Color(0xFF9C917A);

  /// Everything that points at the sky, links or measures: titles,
  /// leaders, links, the focus ring and the moving pointers on scales.
  static const signalAmber = Color(0xFFF2A54C);
}

extension on Color {
  Color get muted {
    final hsv = HSVColor.fromColor(this);
    return hsv.withSaturation(hsv.saturation * 0.45).toColor();
  }
}
