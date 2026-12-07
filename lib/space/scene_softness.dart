import 'package:flutter/foundation.dart';

/// A soft scene is drawn small, blurred and scaled up. It costs far less
/// to draw, and the blur hides its low resolution.
@immutable
class SceneSoftness {
  const SceneSoftness({this.scale = 1, this.blur = 0})
    : assert(scale > 0 && scale <= 1 && blur >= 0);

  static const sharp = SceneSoftness();

  static const soft = SceneSoftness(scale: 0.25, blur: 1.5);

  /// The drawn scene's logical pixels for each logical pixel of the window.
  final double scale;

  /// The blur's sigma, in the drawn scene's logical pixels.
  final double blur;

  bool get isSharp => scale == 1 && blur == 0;

  /// The blur reads past the edge of what is drawn; the border keeps that
  /// edge out of the window.
  double get border => isSharp ? 0 : (3 * blur).ceilToDouble() + 1;

  @override
  bool operator ==(Object other) =>
      other is SceneSoftness && other.scale == scale && other.blur == blur;

  @override
  int get hashCode => Object.hash(scale, blur);
}
