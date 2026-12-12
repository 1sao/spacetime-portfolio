import 'package:material_ui/material_ui.dart';

/// A card that shows its ripple over [child]. Under [child], pictures and
/// colored areas would hide the ripple.
class TappableCard extends StatelessWidget {
  const TappableCard({super.key, this.color, required this.child});

  /// Null for the theme's card color.
  final Color? color;

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    color: color,
    child: Stack(
      fit: .passthrough,
      children: [
        child,
        Positioned.fill(
          child: Material(
            type: .transparency,
            child: InkWell(onTap: () {}),
          ),
        ),
      ],
    ),
  );
}
