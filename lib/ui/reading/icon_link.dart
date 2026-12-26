import 'package:material_ui/material_ui.dart';
import 'package:pixelarticons/pixelarticons.dart';

import '../colors.dart';
import '../previews.dart';
import '../spacing.dart';
import '../type.dart';
import 'site_link.dart';

class IconLink extends StatelessWidget {
  const IconLink({
    super.key,
    required this.icon,
    required this.label,
    required this.uri,
    required this.direction,
  });

  final IconData icon;
  final String label;
  final Uri uri;

  /// The direction from the icon to the label.
  final Axis direction;

  /// The icons are drawn on a grid of 24 by 24 pixels.
  static const _iconSize = 24 * SiteSpacing.pixel;

  @override
  Widget build(BuildContext context) => SiteLink(
    uri: uri,
    builder: (context, highlight) {
      final (color, backgroundColor) = switch (highlight) {
        .none => (SiteColors.signalAmber, SiteColors.panelRim),
        .hovered || .focused => (SiteColors.panelRim, SiteColors.signalAmber),
      };
      return ColoredBox(
        color: backgroundColor,
        isAntiAlias: false,
        child: Container(
          height: switch (direction) {
            .horizontal => 72,
            .vertical => 92,
          },
          padding: const .symmetric(horizontal: SiteSpacing.xs),
          child: Flex(
            direction: direction,
            mainAxisAlignment: .center,
            spacing: switch (direction) {
              .horizontal => SiteSpacing.xs,
              .vertical => SiteSpacing.pixel,
            },
            children: [
              Icon(icon, size: _iconSize, color: color),
              Flexible(
                child: SelectionContainer.disabled(
                  child: FittedBox(
                    fit: .scaleDown,
                    child: Text(
                      label.toUpperCase(),
                      semanticsLabel: label,
                      style: context.type.listLabel.copyWith(color: color),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

@ReadingPreview('IconLink')
Widget iconLinkPreview() => IconLink(
  icon: Pixel.mail,
  label: 'Email',
  uri: Uri.parse('https://example.com'),
  direction: .horizontal,
);
