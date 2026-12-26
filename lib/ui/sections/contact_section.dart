import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixelarticons/pixelarticons.dart';

import '../../content/site_content.dart';
import '../../cv/cv_files.dart';
import '../../cv/cv_provider.dart';
import '../colors.dart';
import '../reading/body_text.dart';
import '../reading/cv_overview.dart';
import '../reading/icon_link.dart';
import '../reading/section_frame.dart';
import '../reading/section_heading.dart';
import '../spacing.dart';

class ContactSection extends ConsumerWidget {
  const ContactSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cv = ref.watch(cvProvider).value;
    return SectionFrame(
      heading: const SectionHeading(.contact),
      spacing: SiteSpacing.headingGap,
      children: [
        const BodyText("I'm open to full-time, part-time, and contract work."),
        ColoredBox(
          color: SiteColors.panelOutline,
          isAntiAlias: false,
          child: Padding(
            padding: const .all(SiteSpacing.pixel),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: SiteSpacing.pixel,
              children: [
                const _ContactLinks(),
                if (cv != null) CvOverview(cv),
                IconLink(
                  icon: Pixel.download,
                  label: 'Open the full CV',
                  uri: cvPdfUri,
                  direction: .horizontal,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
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
    builder: (context, constraints) => Row(
      spacing: SiteSpacing.pixel,
      children: [
        for (final (icon, label, uri) in _links)
          Expanded(
            child: IconLink(
              icon: icon,
              label: label,
              uri: uri,
              direction: constraints.maxWidth < _minWidthWithLabelsBesideIcons
                  ? .vertical
                  : .horizontal,
            ),
          ),
      ],
    ),
  );
}
