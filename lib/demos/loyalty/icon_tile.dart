import 'package:material_ui/material_ui.dart';

import 'tappable_card.dart';

/// The picture at the top of a [TappableCard]: an icon on a block of color.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.tone});

  final IconData icon;
  final IconTileTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final (background, ink) = switch (tone) {
      .secondary => (colors.secondaryContainer, colors.onSecondaryContainer),
      .tertiary => (colors.tertiaryContainer, colors.onTertiaryContainer),
    };
    return CustomPaint(
      painter: _BackgroundPainter(
        color: background,
        cornerRadius: TappableCard.cornerRadiusOf(context),
      ),
      child: Center(child: Icon(icon, size: 40, color: ink)),
    );
  }
}

/// Fills a box that has round corners only at its top.
class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter({required this.color, required this.cornerRadius});

  final Color color;
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final paint = Paint()..color = color;
    // Draw a box with four equal corners, then fill in the lower two. A box
    // with only two round corners needs its own GPU program, and the page
    // stutters while that program compiles.
    canvas
      ..drawRRect(.fromRectAndRadius(box, .circular(cornerRadius)), paint)
      ..drawRect(
        .fromLTRB(0, box.bottom - cornerRadius, box.right, box.bottom),
        paint,
      );
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) =>
      color != oldDelegate.color || cornerRadius != oldDelegate.cornerRadius;
}

enum IconTileTone { secondary, tertiary }
