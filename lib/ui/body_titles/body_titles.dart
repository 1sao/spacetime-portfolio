import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/content.dart';
import '../../providers.dart';
import '../../scene/frame_loop.dart';
import '../../scene/page_scroll.dart';
import '../../scene/shots/highlighted_body.dart';
import '../../space/system/body.dart';
import '../../viewport/lifecycle_resumed.dart';
import '../section_scroller.dart';
import 'body_hit_circle.dart';
import 'body_title.dart';
import 'leader.dart';
import 'leader_painter.dart';
import 'leaders_provider.dart';
import 'title_reveal.dart';
import 'title_reveal_style.dart';

/// The titles of the bodies, with leaders from the bodies to them. They show
/// while the bodies are lined up.
class BodyTitles extends HookConsumerWidget {
  const BodyTitles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frame = ref.watch(frameSnapshotListenableProvider);
    final opacity = useListenableSelector(
      frame,
      () => _opacityAt(frame.value.clocks.orbitTime),
    );
    if (opacity == 0) return const SizedBox.shrink();
    return Opacity(
      opacity: opacity,
      child: const _FixedOnScreen(child: _TitlesAndLeaders()),
    );
  }
}

/// The scene stands still while the page scrolls over it, so [child] does
/// too.
class _FixedOnScreen extends HookConsumerWidget {
  const _FixedOnScreen({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageOffset = useListenable(
      ref.watch(pageScrollControllerProvider).pageOffset,
    );
    return Transform.translate(
      offset: Offset(0, pageOffset.value),
      child: child,
    );
  }
}

class _TitlesAndLeaders extends HookConsumerWidget {
  const _TitlesAndLeaders();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bodiesBySection = ref.watch(bodiesBySectionProvider);
    final leaders = ref.watch(leadersListenableProvider);
    final highlightedBody = ref.watch(highlightedBodyProvider);

    final revealStyle = ref.watch(titleRevealStyleProvider);

    final sectionCount = bodiesBySection.length;
    final reveal = useAnimationController(
      duration: TitleReveal.durationOf(sectionCount, revealStyle),
    );
    final reveals = useMemoized(
      () => [
        for (var index = 0; index < sectionCount; index++)
          TitleReveal.of(
            reveal,
            index: index,
            count: sectionCount,
            style: revealStyle,
          ),
      ],
      [reveal, sectionCount, revealStyle],
    );
    // Play the reveal again when its style changes, so that styles can be
    // compared.
    useEffect(() {
      reveal.forward(from: 0);
      return null;
    }, [reveal, revealStyle]);

    // When the titles go away, no hover or focus event ends, so clear the
    // highlight here.
    useEffect(
      () =>
          () => highlightedBody.value = null,
      [highlightedBody],
    );

    // Each hover and each focus adds one entry. The latest one wins.
    final highlightRequests = useRef(<Body>[]).value;

    void updateHighlight() =>
        highlightedBody.value = ref.read(isLifecycleResumedProvider)
        ? highlightRequests.lastOrNull
        : null;

    // Show no highlight while the app is not resumed, but keep the requests:
    // when it resumes, the pointer can still be on a title, and no new hover
    // event comes.
    ref.listen(isLifecycleResumedProvider, (_, _) => updateHighlight());

    void highlight(Body body, bool isHighlighted) {
      isHighlighted
          ? highlightRequests.add(body)
          : highlightRequests.remove(body);
      updateHighlight();
    }

    final textHeight = BodyTitle.textHeightOf(context);
    return Stack(
      fit: .expand,
      children: [
        CustomPaint(
          painter: LeaderPainter(
            leaders,
            reveals,
            devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          ),
        ),
        for (final (index, MapEntry(key: section, value: body))
            in bodiesBySection.entries.indexed)
          BodyHitCircle(
            leaders: leaders,
            index: index,
            onHover: (isHovered) => highlight(body, isHovered),
            onTap: () => ref.read(sectionScrollerProvider).scrollTo(section.id),
          ),
        CustomMultiChildLayout(
          delegate: _TitlesDelegate(
            leaders,
            textHeight: textHeight,
            devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          ),
          children: [
            for (final (index, MapEntry(key: section, value: body))
                in bodiesBySection.entries.indexed)
              LayoutId(
                id: index,
                child: _SubpixelShift(
                  leaders: leaders,
                  index: index,
                  child: _Title(
                    section: section,
                    body: body,
                    leaders: leaders,
                    index: index,
                    reveal: reveals[index],
                    onHighlightChanged: (isHighlighted) =>
                        highlight(body, isHighlighted),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Title extends HookConsumerWidget {
  const _Title({
    required this.section,
    required this.body,
    required this.leaders,
    required this.index,
    required this.reveal,
    required this.onHighlightChanged,
  });

  final Section section;
  final Body body;
  final ValueListenable<List<Leader>?> leaders;
  final int index;
  final TitleReveal reveal;
  final ValueChanged<bool> onHighlightChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final highlightedBody = ref.watch(highlightedBodyProvider);
    return BodyTitle(
      section: section,
      lean: useListenableSelector(
        leaders,
        () => leaders.value?[index].lean ?? LeaderLean.right,
      ),
      reveal: reveal,
      isHighlighted: useListenableSelector(
        highlightedBody,
        () => highlightedBody.value == body,
      ),
      onHighlightChanged: onHighlightChanged,
      onTap: () => ref.read(sectionScrollerProvider).scrollTo(section.id),
    );
  }
}

/// Puts each title at its leader's end. It moves the titles in layout, not in
/// paint as a [Flow] does, so their semantics move with them.
class _TitlesDelegate extends MultiChildLayoutDelegate {
  _TitlesDelegate(
    this.leaders, {
    required this.textHeight,
    required this.devicePixelRatio,
  }) : super(relayout: leaders);

  final ValueListenable<List<Leader>?> leaders;
  final double textHeight;
  final double devicePixelRatio;

  @override
  void performLayout(Size size) {
    for (var index = 0; hasChild(index); index++) {
      final titleSize = layoutChild(index, BoxConstraints.loose(size));
      final leader = leaders.value?[index];
      if (leader == null) continue;
      final cornerInTitle = BodyTitle.cornerOffset(
        titleSize,
        leader.lean,
        textHeight: textHeight,
      );
      // Leave the last part of a device pixel to _SubpixelShift.
      final shift = leader.subpixelShift(devicePixelRatio);
      positionChild(index, leader.corner - Offset(0, shift) - cornerInTitle);
    }
  }

  @override
  bool shouldRelayout(_TitlesDelegate oldDelegate) =>
      oldDelegate.leaders != leaders ||
      oldDelegate.textHeight != textHeight ||
      oldDelegate.devicePixelRatio != devicePixelRatio;
}

/// Moves a title down by less than a device pixel, onto its leader's end.
class _SubpixelShift extends HookWidget {
  const _SubpixelShift({
    required this.leaders,
    required this.index,
    required this.child,
  });

  final ValueListenable<List<Leader>?> leaders;

  /// The title's place in [leaders].
  final int index;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final shift = useListenableSelector(
      leaders,
      () => leaders.value?[index].subpixelShift(devicePixelRatio) ?? 0,
    );
    // Move the drawn title as an image, because Flutter draws a line of text
    // only on whole rows of device pixels. Without this, the text jumps a
    // pixel at a time while its leader moves smoothly.
    return Transform.translate(
      offset: Offset(0, shift),
      filterQuality: FilterQuality.low,
      child: child,
    );
  }
}

extension on Leader {
  /// How far, in logical pixels, the leader's end is below the top edge of
  /// its device pixel.
  double subpixelShift(double devicePixelRatio) {
    final endInDevicePixels = corner.dy * devicePixelRatio;
    return (endInDevicePixels - endInDevicePixels.floorToDouble()) /
        devicePixelRatio;
  }
}

/// The bodies are lined up at orbit time 0.
double _opacityAt(double orbitTime) =>
    1 - (orbitTime.abs() / _orbitTimeToFadeOut).clamp(0.0, 1.0);

const _orbitTimeToFadeOut = 0.13;
