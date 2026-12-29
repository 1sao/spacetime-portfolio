import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../viewport/window_size.dart';
import '../reading/body_text.dart';
import '../reading/first_line.dart';
import '../reading/heading.dart';
import '../reading/portrait.dart';
import '../reading/section_frame.dart';
import '../type.dart';

class AboutSection extends ConsumerWidget {
  const AboutSection({super.key});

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
          '[Two or three sentences about my work: the platforms, the kind of '
          'teams, what I care about in an app.]',
        ),
        if (portraitPlacement == .betweenParagraphs)
          const Center(child: Portrait(maxSize: 360)),
        const BodyText('[Where I work now, and what I look for next.]'),
      ],
    );
    return switch (portraitPlacement) {
      .besideText => Row(
        crossAxisAlignment: .start,
        spacing: 40,
        children: [
          Expanded(flex: 2, child: text),
          const Expanded(
            child: Align(alignment: .topRight, child: Portrait(maxSize: 240)),
          ),
        ],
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
