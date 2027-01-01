import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../content/content.dart';
import '../providers.dart';
import '../scene/framing/reading_screen_geometry.dart';
import '../scene/render/loading/scene_detail.dart';
import '../scene/render/loading/scene_shown.dart';
import '../scene/render/opaque_surface.dart';
import '../scene/shots/landing_drag_shot_decorator_provider.dart';
import '../space/scroll/section_span.dart';
import '../viewport/motion.dart';
import '../viewport/reading_panel.dart';
import '../viewport/window_size.dart';
import 'colors.dart';
import 'corners.dart';
import 'hooks.dart';
import 'line_break_selection.dart';
import 'pixel_panel.dart';
import 'previews.dart';
import 'reading/playground/overflow_hit_area.dart';
import 'section_scroller.dart';
import 'sections/about_section.dart';
import 'sections/contact_section.dart';
import 'sections/credits_section.dart';
import 'sections/personal_section.dart';
import 'sections/work_section.dart';
import 'spacing.dart';
import 'tab_skipped_selection_area.dart';
import 'warmup/reading_screen_warm_up.dart';

class ReadingScreen extends HookConsumerWidget {
  const ReadingScreen({
    super.key,
    required this.contentKey,
    required this.opaqueSurfaces,
    required this.pageHeight,
  });

  /// The key of the [StackableRepaintBoundary] around everything that the
  /// reading screen draws.
  final GlobalKey contentKey;

  final OpaqueSurfaceRegistry opaqueSurfaces;

  /// The page measures itself again when it changes.
  final ValueListenable<double?> pageHeight;

  static const _riseHeight = 6.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final window = ref.watch(windowSizeProvider);
    final sectionKeys = useMemoized(
      () => {
        for (final id in SectionId.values) id: GlobalKey(debugLabel: id.name),
      },
    );
    final scroll = Scrollable.of(context).position;
    final isLandingStationShown = useIsLandingStationShown(ref);
    final rise = useAnimationController(
      duration: const Duration(milliseconds: 350),
      upperBound: _riseHeight,
    );

    final isSceneShown = ref.watch(isSceneShownProvider(SceneDetail.full));
    final isDragging = useValueListenable(
      ref.watch(landingDragShotDecoratorProvider).isDragging,
    );
    final isMotionReduced = ref.watch(isMotionReducedProvider);
    final isAway =
        isLandingStationShown &&
        !isMotionReduced &&
        (!isSceneShown || isDragging);
    // 1 while the reading screen is below the view, and 0 in its place.
    final drop = useAnimationController(initialValue: isAway ? 1 : 0);
    useEffect(() {
      void move() => isAway
          ? drop.animateTo(1, duration: _leaveTime, curve: Curves.easeInOut)
          : drop.animateTo(
              0,
              duration: _returnTime,
              curve: Curves.easeOutCubic,
            );
      if (!isLandingStationShown) {
        move();
        return null;
      }
      return Timer(isAway ? _leaveDelay : _returnDelay, move).cancel;
    }, [isAway, isLandingStationShown]);
    // Enough to leave the view: while the Landing's station shows, the reading
    // screen's top is in the lower half of the view.
    final dropHeight = window.largeHeight / 2;
    double shift() => drop.value * dropHeight - rise.value;

    // The scroll offsets at which [section]'s top and bottom reach the top
    // of the view, without the shift of the reading screen.
    SectionSpan spanOf(SectionId section) {
      final readingScreen = context.findRenderObject()!;
      final box =
          sectionKeys[section]!.currentContext!.findRenderObject()!
              as RenderBox;
      final topInContent = box
          .localToGlobal(
            Offset.zero,
            ancestor: contentKey.currentContext!.findRenderObject(),
          )
          .dy;
      final top =
          RenderAbstractViewport.of(readingScreen)
              .getOffsetToReveal(readingScreen, 0)
              .offset +
          topInContent;
      return SectionSpan(top: top, bottom: top + box.size.height);
    }

    final geometryNotifier = ref.read(
      measuredReadingScreenGeometryProvider.notifier,
    );
    void measurePage() {
      if (!context.mounted) return;
      geometryNotifier.geometry = ReadingScreenGeometry(
        sections: [
          for (final section in ref.read(sectionsProvider)) spanOf(section.id),
        ],
        // As with the address bar hidden, so the track stays put when the
        // bar moves.
        maxScroll: math.max(
          0,
          scroll.maxScrollExtent +
              scroll.viewportDimension -
              window.largeHeight,
        ),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => measurePage());
    // Without a page, the frame loop has no scroll to read.
    useEffect(() => geometryNotifier.clear, const []);
    useEffect(() {
      pageHeight.addListener(measurePage);
      return () => pageHeight.removeListener(measurePage);
    }, [pageHeight, window]);

    void riseTo(double target) =>
        rise.animateTo(target, curve: Curves.easeOutExpo);

    // Lower the reading screen when the cover goes. Without this, it stays
    // raised: removing the cover does not call its onExit.
    useEffect(() {
      if (!isLandingStationShown) riseTo(0);
      return null;
    }, [isLandingStationShown]);

    final sections = [
      for (final section in ref.watch(sectionsProvider))
        KeyedSubtree(key: sectionKeys[section.id], child: section.id.widget),
    ];
    final cover = isLandingStationShown
        ? _LandingCover(
            onHover: (isHovered) => riseTo(isHovered ? _riseHeight : 0),
            onTap: () =>
                ref.read(sectionScrollerProvider).scrollTo(SectionId.about),
          )
        : null;
    return AnimatedBuilder(
      animation: Listenable.merge([rise, drop]),
      builder: (context, child) =>
          Transform.translate(offset: Offset(0, shift()), child: child),
      child: StackableRepaintBoundary(
        key: contentKey,
        child: window.widthClass.sectionLayout == SectionLayout.panel
            ? _Panel(
                window: window,
                sections: sections,
                cover: cover,
                opaqueSurfaces: opaqueSurfaces,
              )
            : _Cards(
                window: window,
                sections: sections,
                cover: cover,
                opaqueSurfaces: opaqueSurfaces,
              ),
      ),
    );
  }
}

/// Longer than a click, so that a click does not move the reading screen.
const _leaveDelay = Duration(milliseconds: 200);
const _leaveTime = Duration(milliseconds: 500);

/// Lets the bodies move toward their places first, in the arrival and after a
/// drag. Without this, the reading screen is in place long before them.
const _returnDelay = Duration(milliseconds: 1200);
const _returnTime = Duration(milliseconds: 1200);

class _Panel extends StatelessWidget {
  const _Panel({
    required this.window,
    required this.sections,
    required this.cover,
    required this.opaqueSurfaces,
  });

  final WindowSize window;
  final List<Widget> sections;
  final Widget? cover;
  final OpaqueSurfaceRegistry opaqueSurfaces;

  static const _dividerToHeading = 72.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      left: ReadingPanel.of(window.width).left,
      bottom: SiteSpacing.gutter,
    ),
    child: Align(
      alignment: Alignment.topLeft,
      child: _Selectable(
        cover: cover,
        child: _PanelSurface(
          opaqueSurfaceRegistry: opaqueSurfaces,
          borderRadius: SiteCorners.screen,
          width: ReadingPanel.of(window.width).width,
          padding: const EdgeInsets.fromLTRB(
            SiteSpacing.readerPad,
            SiteSpacing.readerTopPad,
            SiteSpacing.readerPad,
            80,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, section) in sections.indexed) ...[
                if (index > 0) ...[
                  const SizedBox(height: SiteSpacing.sectionGap),
                  const ColoredBox(
                    color: SiteColors.dividerLine,
                    // Keep the edges hard. Without this, they blur where the
                    // divider lies between two pixels of the screen.
                    isAntiAlias: false,
                    child: SizedBox(height: SiteSpacing.pixel),
                  ),
                  const SizedBox(height: _dividerToHeading),
                ],
                section,
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _Cards extends StatelessWidget {
  const _Cards({
    required this.window,
    required this.sections,
    required this.cover,
    required this.opaqueSurfaces,
  });

  final WindowSize window;
  final List<Widget> sections;
  final Widget? cover;
  final OpaqueSurfaceRegistry opaqueSurfaces;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      SiteSpacing.gutter,
      0,
      SiteSpacing.gutter,
      SiteSpacing.gutter,
    ),
    child: _Selectable(
      cover: cover,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 0.3 * window.largeHeight,
        children: [
          for (final section in sections)
            _PanelSurface(
              opaqueSurfaceRegistry: opaqueSurfaces,
              borderRadius: SiteCorners.cardPhone,
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 36),
              child: section,
            ),
        ],
      ),
    ),
  );
}

class _PanelSurface extends StatelessWidget {
  const _PanelSurface({
    required this.opaqueSurfaceRegistry,
    required this.borderRadius,
    this.width,
    required this.padding,
    required this.child,
  });

  final OpaqueSurfaceRegistry opaqueSurfaceRegistry;
  final BorderRadius borderRadius;
  final double? width;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => OpaqueSurface(
    registry: opaqueSurfaceRegistry,
    borderRadius: borderRadius,
    child: CustomPaint(
      painter: const PixelPanelPainter(),
      child: Container(
        width: width,
        padding: padding,
        child: OverflowHitArea(child: child),
      ),
    ),
  );
}

/// A [SelectionArea] takes the clicks and drags on everything in it, so
/// [cover] lies outside it.
class _Selectable extends StatelessWidget {
  const _Selectable({required this.cover, required this.child});

  final Widget? cover;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      TabSkippedSelectionArea(child: LineBreakSelection(child: child)),
      if (cover case final cover?) Positioned.fill(child: cover),
    ],
  );
}

/// While the Landing shows, a click on the reading screen goes to About and
/// selects no text. The cover handles only taps, so a swipe on it still
/// scrolls the page.
class _LandingCover extends StatelessWidget {
  const _LandingCover({required this.onHover, required this.onTap});

  final ValueChanged<bool> onHover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    onEnter: (_) => onHover(true),
    onExit: (_) => onHover(false),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
    ),
  );
}

extension on SectionId {
  Widget get widget => switch (this) {
    SectionId.about => const AboutSection(),
    SectionId.work => const WorkSection(),
    SectionId.personal => const PersonalSection(),
    SectionId.contact => const ContactSection(),
    SectionId.credits => const CreditsSection(),
  };
}

@PagePreview('ReadingScreen')
Widget readingScreenPreview() => ReadingScreen(
  contentKey: GlobalKey(),
  opaqueSurfaces: OpaqueSurfaceRegistry(),
  pageHeight: ValueNotifier(null),
);
