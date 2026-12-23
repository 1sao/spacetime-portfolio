import 'package:material_ui/material_ui.dart';

/// A [Material] without its own shape animation. A brand's blend would restart
/// that animation on each frame, so the corners would change only after the
/// blend. [Card] has no parameter to turn it off.
class BlendingMaterial extends Material {
  const BlendingMaterial({
    super.key,
    super.color,
    super.elevation,
    super.shape,
    super.borderRadius,
    super.clipBehavior,
    super.child,
  }) : super(animationDuration: Duration.zero);
}
