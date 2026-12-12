import 'package:material_ui/material_ui.dart';

/// A card's picture: an icon on a block of color.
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
    return ColoredBox(
      color: background,
      child: Center(child: Icon(icon, size: 40, color: ink)),
    );
  }
}

enum IconTileTone { secondary, tertiary }
