import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// A soft scene is drawn small, blurred and scaled up. It costs far less
/// to draw, and the blur hides its low resolution.
@immutable
class SceneSoftness {
  const SceneSoftness({this.scale = 1, this.blur = 0})
    : assert(scale > 0 && scale <= 1 && blur >= 0);

  static const sharp = SceneSoftness();

  static const soft = SceneSoftness(scale: 0.25, blur: 1.5);

  /// How large the scene is drawn, compared with the screen, on each axis:
  /// 1 is full size, 0.5 is half the width and half the height.
  final double scale;

  /// The blur's sigma, in the drawn scene's logical pixels.
  final double blur;

  /// The blur's sigma once the drawn scene is scaled up to the screen, in the
  /// screen's logical pixels.
  double get _scaledBlur => blur / scale;

  bool get isSharp => scale == 1 && blur == 0;

  /// The blur reads past the edge of what is drawn; the border keeps that
  /// edge off the screen.
  double get border => isSharp ? 0 : (3 * blur).ceilToDouble() + 1;

  SceneSoftness copyWith({double? scale, double? blur}) =>
      SceneSoftness(scale: scale ?? this.scale, blur: blur ?? this.blur);

  /// The softness at [fraction]: 0 is sharp, 1 is this.
  ///
  /// The blur on the screen grows evenly. The scale goes down only as far as
  /// the blur hides the lower resolution.
  SceneSoftness at(double fraction) {
    if (fraction == 0 || isSharp) return sharp;
    final scaledBlur = _scaledBlur * fraction;
    // The lowest scale whose pixels the blur still hides.
    final drawnScale = (blur / scaledBlur).clamp(scale, 1.0);
    return SceneSoftness(scale: drawnScale, blur: scaledBlur * drawnScale);
  }

  SceneSoftness atLeastAsSoftAs(SceneSoftness other) => SceneSoftness(
    scale: math.min(scale, other.scale),
    blur: math.max(blur, other.blur),
  );

  @override
  bool operator ==(Object other) =>
      other is SceneSoftness && other.scale == scale && other.blur == blur;

  @override
  int get hashCode => Object.hash(scale, blur);
}
