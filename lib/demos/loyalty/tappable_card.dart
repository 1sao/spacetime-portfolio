import 'package:material_ui/material_ui.dart';

import 'blending_material.dart';

/// A card that shows its ripple over [child]. Under [child], pictures and
/// colored areas would hide the ripple.
///
/// It does not clip [child], because a clip would need GPU programs of its own,
/// and the page would stutter while they compile. A colored area at the card's
/// top or bottom must round its own corners by [cornerRadiusOf].
class TappableCard extends StatelessWidget {
  const TappableCard({super.key, this.color, required this.child});

  /// Null for the theme's card color.
  final Color? color;

  final Widget child;

  static double cornerRadiusOf(BuildContext context) {
    final shape = CardTheme.of(context).shape! as RoundedRectangleBorder;
    return (shape.borderRadius as BorderRadius).topLeft.x;
  }

  @override
  Widget build(BuildContext context) {
    final cardTheme = CardTheme.of(context);
    return BlendingMaterial(
      color: color ?? cardTheme.color,
      shape: cardTheme.shape,
      child: Stack(
        fit: .passthrough,
        children: [
          child,
          Positioned.fill(
            child: Material(
              type: .transparency,
              child: InkWell(
                borderRadius: .circular(cornerRadiusOf(context)),
                onTap: () {},
              ),
            ),
          ),
        ],
      ),
    );
  }
}
