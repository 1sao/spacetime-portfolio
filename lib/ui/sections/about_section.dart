import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../viewport/window_size.dart';
import '../reading/body_text.dart';
import '../reading/first_line.dart';
import '../reading/heading.dart';
import '../reading/portrait.dart';
import '../reading/portrait_images.dart';
import '../reading/section_frame.dart';
import '../spacing.dart';
import '../type.dart';

class AboutSection extends ConsumerWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final portraitPlacement = _PortraitPlacement.of(
      ref.watch(windowSizeProvider.select((window) => window.widthClass)),
      hasPortraitFailed: ref.watch(portraitImagesProvider).hasError,
    );
    final greeting = Heading(
      "Hi. I'm Ihor\nPakharenko",
      level: 1,
      style: context.type.sectionHeading,
    );
    return SectionFrame(
      heading: switch (portraitPlacement) {
        .besideGreeting => Row(
          mainAxisAlignment: .spaceBetween,
          spacing: SiteSpacing.gutter,
          children: [
            Flexible(child: greeting),
            const Portrait(maxSize: 128),
          ],
        ),
        .betweenParagraphs || .hidden => greeting,
      },
      children: [
        const FirstLine('I make software. Often for mobile devices.'),
        const BodyText(
          '[Two or three sentences about my work: the platforms, the kind of '
          'teams, what I care about in an app.]',
        ),
        if (portraitPlacement == .betweenParagraphs)
          const Center(child: Portrait(maxSize: 360)),
        const BodyText('[Where I work now, and what I look for next.]'),
      ],
    );
  }
}

enum _PortraitPlacement {
  besideGreeting,
  betweenParagraphs,
  hidden;

  // Put the portrait beside the greeting only where both fit. They do not fit
  // in an expanded window, because its text is narrower than a medium window's.
  static _PortraitPlacement of(
    WidthClass widthClass, {
    required bool hasPortraitFailed,
  }) => switch (widthClass) {
    _ when hasPortraitFailed => hidden,
    .medium || .large => besideGreeting,
    .compact || .expanded => betweenParagraphs,
  };
}
