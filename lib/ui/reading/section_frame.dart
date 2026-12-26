import 'package:material_ui/material_ui.dart';

import '../previews.dart';
import '../spacing.dart';
import 'body_text.dart';
import 'first_line.dart';
import 'section_heading.dart';

class SectionFrame extends StatelessWidget {
  const SectionFrame({
    super.key,
    required this.heading,
    this.spacing = SiteSpacing.paragraph,
    required this.children,
  });

  final Widget heading;
  final double spacing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      heading,
      const SizedBox(height: SiteSpacing.headingGap),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: spacing,
        children: children,
      ),
    ],
  );
}

@ReadingPreview('SectionFrame')
Widget sectionFramePreview() => const SectionFrame(
  heading: SectionHeading(.about),
  children: [
    FirstLine('[One line: who I am and what I build.]'),
    BodyText('[Where I work now, and what I look for next.]'),
  ],
);
