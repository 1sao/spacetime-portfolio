import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/content.dart';
import '../../scene/pixel_art/pixel_text.dart';
import '../colors.dart';
import '../corners.dart';
import '../keyboard_focus_painter.dart';
import '../previews.dart';
import '../spacing.dart';
import '../type.dart';
import 'leader.dart';
import 'leader_painter.dart';
import 'title_reveal.dart';

/// A link to [section] displayed for each body.
class BodyTitle extends HookWidget {
  const BodyTitle({
    super.key,
    required this.section,
    required this.lean,
    required this.reveal,
    required this.isHighlighted,
    required this.onHighlightChanged,
    required this.onTap,
    this.hasPixelLabels = false,
  });

  final Section section;
  final LeaderLean lean;
  final TitleReveal reveal;
  final bool isHighlighted;
  final ValueChanged<bool> onHighlightChanged;
  final VoidCallback onTap;
  final bool hasPixelLabels;

  static const hitPadding = SiteSpacing.xs;
  static const _textToUnderlinePadding = 5.0;
  static const _underlineToDescriptorPadding = 6.0;

  @override
  Widget build(BuildContext context) {
    final hasKeyboardFocus = useState(false);
    final type = context.type;
    final title = section.title;
    final descriptor = section.descriptor;

    return Semantics(
      container: true,
      link: true,
      label: [title, ?descriptor].join(': '),
      child: FocusableActionDetector(
        onShowFocusHighlight: (isShown) {
          hasKeyboardFocus.value = isShown;
          onHighlightChanged(isShown);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => onTap(),
          ),
          // On the web, Enter gives this intent.
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) => onTap(),
          ),
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => onHighlightChanged(true),
          onExit: (_) => onHighlightChanged(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.all(hitPadding),
                child: CustomPaint(
                  foregroundPainter: hasKeyboardFocus.value
                      ? const KeyboardFocusPainter(
                          borderRadius: SiteCorners.titleFocus,
                        )
                      : null,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: lean.titleAlignment,
                    children: [
                      ClipRect(
                        clipper: _WipeClipper(reveal.title, lean),
                        child: Container(
                          padding: const EdgeInsets.only(
                            bottom: _textToUnderlinePadding,
                          ),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: SiteColors.signalAmber,
                                width: LeaderPainter.strokeWidth,
                              ),
                            ),
                          ),
                          child:
                              hasPixelLabels &&
                                  PixelText.canShow(title.toUpperCase())
                              ? PixelText(
                                  title.toUpperCase(),
                                  color: isHighlighted
                                      ? SiteColors.lampWhite
                                      : SiteColors.signalAmber,
                                  height: textHeightOf(context),
                                )
                              : Text(
                                  title.toUpperCase(),
                                  softWrap: false,
                                  style: isHighlighted
                                      ? type.bodyTitle.copyWith(
                                          color: SiteColors.lampWhite,
                                        )
                                      : type.bodyTitle,
                                ),
                        ),
                      ),
                      // TODO: Hide the descriptors that do not fit, without
                      // letting them flicker as the bodies move.
                      if (descriptor != null) ...[
                        const SizedBox(height: _underlineToDescriptorPadding),
                        FadeTransition(
                          opacity: reveal.title,
                          child: Text(
                            descriptor,
                            softWrap: false,
                            style: isHighlighted
                                ? type.bodyDescriptor.copyWith(
                                    color: SiteColors.softCream,
                                  )
                                : type.bodyDescriptor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Where the leader's end must be in a title of [size].
  static Offset cornerOffset(
    Size size,
    LeaderLean lean, {
    required double textHeight,
  }) => Offset(
    switch (lean) {
      LeaderLean.left => size.width - hitPadding,
      LeaderLean.right => hitPadding,
    },
    hitPadding +
        textHeight +
        _textToUnderlinePadding +
        LeaderPainter.strokeWidth / 2,
  );

  /// The height of the title's text.
  static double textHeightOf(BuildContext context) =>
      _lineHeightOf(context, context.type.bodyTitle);

  static double _lineHeightOf(BuildContext context, TextStyle style) {
    final fontSize = MediaQuery.textScalerOf(context).scale(style.fontSize!);
    // Flutter draws a line with its height rounded to whole pixels.
    return (fontSize * style.height!).roundToDouble();
  }
}

/// Shows the title from its leader's end on.
class _WipeClipper extends CustomClipper<Rect> {
  const _WipeClipper(this.progress, this.lean) : super(reclip: progress);

  final Animation<double> progress;
  final LeaderLean lean;

  @override
  Rect getClip(Size size) {
    // Letters can reach out of their text's box, so clip only the wipe's
    // edge, and nothing once the wipe ends.
    if (progress.value == 1) return Rect.largest;
    final shownWidth = size.width * progress.value;
    const open = Rect.largest;
    return switch (lean) {
      LeaderLean.left => Rect.fromLTRB(
        size.width - shownWidth,
        open.top,
        open.right,
        open.bottom,
      ),
      LeaderLean.right => Rect.fromLTRB(
        open.left,
        open.top,
        shownWidth,
        open.bottom,
      ),
    };
  }

  @override
  bool shouldReclip(_WipeClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.lean != lean;
}

extension on LeaderLean {
  CrossAxisAlignment get titleAlignment => switch (this) {
    LeaderLean.left => CrossAxisAlignment.end,
    LeaderLean.right => CrossAxisAlignment.start,
  };
}

@PagePreview('BodyTitle')
Widget bodyTitlePreview() => BodyTitle(
  section: const Section(
    id: SectionId.work,
    title: 'Work',
    descriptor: '13 tenants · 1M+ downloads',
  ),
  lean: LeaderLean.right,
  reveal: TitleReveal.of(kAlwaysCompleteAnimation, index: 0, count: 1),
  isHighlighted: false,
  onHighlightChanged: (_) {},
  onTap: () {},
);
