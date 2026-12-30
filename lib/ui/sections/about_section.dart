import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../utils/coerce.dart';
import '../../viewport/window_size.dart';
import '../reading/body_text.dart';
import '../reading/first_line.dart';
import '../reading/heading.dart';
import '../reading/portrait.dart';
import '../reading/section_frame.dart';
import '../spacing.dart';
import '../type.dart';

class AboutSection extends ConsumerWidget {
  const AboutSection({super.key});

  static const _maxPortraitSizeBesideText = 260.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portraitPlacement = _PortraitPlacement.of(
      ref.watch(windowSizeProvider.select((window) => window.widthClass)),
    );
    final text = SectionFrame(
      heading: Heading(
        "Hi. I'm Ihor",
        level: 1,
        style: context.type.sectionHeading,
      ),
      children: [
        const FirstLine('I make software. Often for mobile devices.'),
        const BodyText(
          '[Two or three sentences about my work: for how long I have done '
          'it, the platforms, and the kind of teams. The tools that I use '
          'most, and the one that I use more and more. Then one longer '
          'sentence about what I care about in an app: for the people who use '
          'it, and for the people who work on its code after me.]',
        ),
        if (portraitPlacement == .betweenParagraphs)
          const Center(child: Portrait(maxSize: 360)),
        const BodyText(
          '[Where I work now, and what I look for next. One more sentence '
          'about what I do outside work, and where I go when I need a rest '
          'from it.]',
        ),
      ],
    );
    return switch (portraitPlacement) {
      .besideText => LayoutBuilder(
        builder: (context, constraints) {
          final columnsWidth = constraints.maxWidth - SiteSpacing.columnGap;
          // Shrink the photo in a narrow panel. Without this, the heading
          // beside it takes two lines.
          final portraitSize = (columnsWidth / 3).coerceAtMost(
            _maxPortraitSizeBesideText,
          );
          return Row(
            crossAxisAlignment: .start,
            spacing: SiteSpacing.columnGap,
            children: [
              Expanded(child: text),
              Portrait(maxSize: portraitSize),
            ],
          );
        },
      ),
      .betweenParagraphs => text,
    };
  }
}

enum _PortraitPlacement {
  besideText,
  betweenParagraphs;

  static _PortraitPlacement of(WidthClass widthClass) => switch (widthClass) {
    .large => besideText,
    .compact || .medium || .expanded => betweenParagraphs,
  };
}
