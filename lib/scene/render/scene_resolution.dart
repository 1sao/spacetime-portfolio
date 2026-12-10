import 'dart:ui';

/// How finely the scene is drawn.
class SceneResolution {
  const SceneResolution({
    required this.pixelRatio,
    required this.skyFocalLength,
    required this.scale,
    required this.border,
  });

  const SceneResolution.sharp({
    required this.pixelRatio,
    required this.skyFocalLength,
  }) : scale = 1,
       border = 0;

  /// The screen's device pixels for each logical pixel.
  final double pixelRatio;

  /// The sky's lattice is made for it (see `FocalLengths.sky`).
  final double skyFocalLength;

  /// How large the scene is drawn, compared with the screen, on each axis:
  /// 1 is full size, 0.5 is half the width and half the height.
  final double scale;

  /// The drawn scene's logical pixels outside the screen, on each side.
  final double border;

  /// Maps [rect] from the screen's logical pixels to the drawn scene's.
  Rect toDrawn(Rect rect) =>
      (rect.topLeft * scale & rect.size * scale).shift(Offset(border, border));
}
