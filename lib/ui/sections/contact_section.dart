import 'package:material_ui/material_ui.dart';
import 'package:pixelarticons/pixelarticons.dart';

import '../../content/site_content.dart';
import '../colors.dart';
import '../reading/body_text.dart';
import '../reading/icon_link.dart';
import '../reading/section_frame.dart';
import '../reading/section_heading.dart';
import '../spacing.dart';

class ContactSection extends StatelessWidget {
  const ContactSection({super.key});

  @override
  Widget build(BuildContext context) => const SectionFrame(
    heading: SectionHeading(.contact),
    spacing: SiteSpacing.headingGap,
    children: [
      BodyText('[One sentence: what kind of work I am open to.]'),
      _ContactLinks(),
    ],
  );
}

class _ContactLinks extends StatelessWidget {
  const _ContactLinks();

  static final _links = <(IconData, String, Uri)>[
    (Pixel.mail, 'Email', contactEmail),
    (
      Pixel.linkedin2,
      'LinkedIn',
      Uri.parse('https://linkedin.com/in/ipakharenko'),
    ),
    (Pixel.github, 'GitHub', Uri.parse('https://github.com/1sao')),
  ];

  static const _minWidthWithLabelsBesideIcons = 620.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ColoredBox(
      color: SiteColors.panelOutline,
      isAntiAlias: false,
      child: Padding(
        padding: const .all(SiteSpacing.pixel),
        child: Row(
          spacing: SiteSpacing.pixel,
          children: [
            for (final (icon, label, uri) in _links)
              Expanded(
                child: IconLink(
                  icon: icon,
                  label: label,
                  uri: uri,
                  direction:
                      constraints.maxWidth < _minWidthWithLabelsBesideIcons
                      ? .vertical
                      : .horizontal,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
