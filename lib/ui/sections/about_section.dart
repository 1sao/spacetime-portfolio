import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../utils/coerce.dart';
import '../../viewport/window_size.dart';
import '../pixel_panel.dart';
import '../reading/body_text.dart';
import '../reading/first_line.dart';
import '../reading/heading.dart';
import '../reading/playground/logo_pile_view.dart';
import '../reading/playground/overflow_hit_area.dart';
import '../reading/portrait.dart';
import '../reading/section_frame.dart';
import '../spacing.dart';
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
      .besideText => AboutPlayArea(
        margins: const .fromLTRB(
          SiteSpacing.readerPad,
          SiteSpacing.readerTopPad,
          SiteSpacing.readerPad,
          SiteSpacing.sectionGap,
        ),
        text: text,
      ),
      .betweenParagraphs => text,
    };
  }
}

/// The [text] with the photo beside it, and the logos of the technologies. The
/// logos can also move in the [margins] around this, which end at the panel's
/// edges and at the divider.
class AboutPlayArea extends HookWidget {
  const AboutPlayArea({super.key, required this.margins, required this.text});

  final EdgeInsets margins;
  final Widget text;

  static const _maxPortraitSize = 260.0;

  // Shrink the photo in a narrow panel. Without this, the heading beside it
  // takes two lines.
  static double _portraitSizeIn(double width) =>
      ((width - SiteSpacing.columnGap) / 3).coerceAtMost(_maxPortraitSize);

  @override
  Widget build(BuildContext context) {
    final textKey = useMemoized(GlobalKey.new);
    final marginsInBorder = margins - const .all(PixelPanelPainter.borderWidth);
    return OverflowHitArea(
      child: Stack(
        clipBehavior: .none,
        fit: .passthrough,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Padding(
              key: textKey,
              // The stack below shows the photo here, over the logos.
              padding: .only(
                right:
                    SiteSpacing.columnGap +
                    _portraitSizeIn(constraints.maxWidth),
              ),
              child: text,
            ),
          ),
          Positioned(
            left: -marginsInBorder.left,
            top: -marginsInBorder.top,
            right: -marginsInBorder.right,
            bottom: -margins.bottom - LogoPileView.heightBelowFloor,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final inMargins = marginsInBorder.deflateRect(
                  Offset.zero & constraints.biggest,
                );
                final portraitSize = _portraitSizeIn(inMargins.width);
                final portrait =
                    inMargins.topRight - Offset(portraitSize, 0) &
                    .square(portraitSize);
                return Stack(
                  children: [
                    LogoPileView(
                      size: constraints.biggest,
                      floorGapWidth: marginsInBorder.left,
                      portrait: portrait,
                      textKey: textKey,
                    ),
                    Positioned.fromRect(
                      rect: portrait,
                      // Without this, the photo takes the pointer from the
                      // logos beside the head, also where it is transparent.
                      child: const IgnorePointer(
                        child: Portrait(maxSize: _maxPortraitSize),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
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
