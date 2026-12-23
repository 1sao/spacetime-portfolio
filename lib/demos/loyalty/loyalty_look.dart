import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// The parts of a brand's look that [ThemeData] has no theme for. A brand sets
/// each to 0 or 1, and the values between show while brands blend.
class LoyaltyLook extends ThemeExtension<LoyaltyLook> {
  const LoyaltyLook({
    required this.couponPaperness,
    required this.navigationBarFloat,
  });

  final double couponPaperness;
  final double navigationBarFloat;

  static LoyaltyLook of(BuildContext context) =>
      Theme.of(context).extension<LoyaltyLook>()!;

  @override
  LoyaltyLook copyWith() => this;

  @override
  LoyaltyLook lerp(LoyaltyLook other, double t) => LoyaltyLook(
    couponPaperness: lerpDouble(couponPaperness, other.couponPaperness, t)!,
    navigationBarFloat: lerpDouble(
      navigationBarFloat,
      other.navigationBarFloat,
      t,
    )!,
  );
}
