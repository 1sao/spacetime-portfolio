import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/framing/landing_station.dart';
import '../scene/shots/landing_drag_shot_decorator_provider.dart';
import '../telemetry/analytics.dart';
import '../telemetry/analytics_event.dart';
import '../viewport/lifecycle_resumed.dart';
import '../viewport/reading_panel.dart';
import '../viewport/window_size.dart';
import 'body_titles/body_titles.dart';
import 'hooks.dart';
import 'reading/heading.dart';
import 'reading_screen.dart';
import 'spacing.dart';
import 'type.dart';

class Landing extends ConsumerStatefulWidget {
  const Landing({super.key});

  @override
  ConsumerState<Landing> createState() => _LandingState();
}

class _LandingState extends ConsumerState<Landing> {
  final _introKey = GlobalKey();

  static const _introMaxWidth = 490.0;
  static const _floorAboveIntro = 44.0;

  @override
  Widget build(BuildContext context) {
    final window = ref.watch(windowSizeProvider);
    final type = context.type;
    final widthClass = window.widthClass;
    final isBesidePanel = widthClass.sectionLayout == SectionLayout.panel;
    final isCompact = widthClass == WidthClass.compact;
    // Set the landing floor again when the text size changes, because the
    // intro's height changes with it.
    MediaQuery.textScalerOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _setLandingFloor());

    return SizedBox(
      height: math.max(
        0,
        window.smallHeight -
            ReadingScreen.landingPeekHeight(widthClass.sectionLayout),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: _DragArea()),
          const Positioned.fill(child: BodyTitles()),
          Positioned(
            left: isBesidePanel
                ? ReadingPanel.of(window.width).left + SiteSpacing.readerPad
                : 20,
            right: isBesidePanel ? null : 20,
            bottom: isCompact ? 26 : 34,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _introMaxWidth),
              child: Column(
                key: _introKey,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Heading('[Name]', level: 1, style: type.ownerName),
                  const SizedBox(height: 10),
                  Text('ANDROID AND FLUTTER DEVELOPER', style: type.roleLabel),
                  const SizedBox(height: 14),
                  Text('[One welcome sentence.]', style: type.welcome),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _setLandingFloor() {
    if (!mounted) return;
    final intro = _introKey.currentContext!.findRenderObject()! as RenderBox;
    // At scroll 0 the Landing's top is the scene's top.
    final introTop = intro
        .localToGlobal(Offset.zero, ancestor: context.findRenderObject())
        .dy;
    ref.read(measuredLandingFloorProvider.notifier).floor =
        introTop - _floorAboveIntro;
  }
}

/// Reports a press or a drag on the Landing while the scene shows the
/// Landing's station.
/// Used for interactivity.
///
/// On touch devices, only a horizontal drag is detected,
/// so that scrolling down is still possible.
class _DragArea extends HookConsumerWidget {
  const _DragArea();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drag = ref.watch(landingDragShotDecoratorProvider);
    final isDragging = useState(false);
    final isLandingStationShown = useIsLandingStationShown(ref);

    void start() {
      isDragging.value = true;
      drag.startDrag();
    }

    void end() {
      if (!isDragging.value) return;
      isDragging.value = false;
      drag.endDrag();
    }

    // The page can scroll under a pointer that is down, such as with a
    // mouse wheel.
    useEffect(() {
      if (!isLandingStationShown) end();
      return null;
    }, [isLandingStationShown]);

    // End the drag when the app stops being resumed. Otherwise a press that
    // stays down keeps the clocks running while the visitor is away.
    ref.listen(isLifecycleResumedProvider, (_, isResumed) {
      if (!isResumed) end();
    });

    // Report only a drag that moved the pointer: a click with no move also
    // ends a drag.
    final hasMoved = useRef(false);
    void update(DragUpdateDetails details) {
      if (details.delta != Offset.zero) hasMoved.value = true;
      drag.dragBy(details.delta.dx, details.delta.dy);
    }

    void handle(DragGestureRecognizer recognizer) {
      recognizer
        // From the press, so the drag counts the recognizer's slop.
        ..dragStartBehavior = DragStartBehavior.down
        ..onDown = (_) {
          hasMoved.value = false;
          start();
        }
        ..onUpdate = update
        ..onCancel = end
        ..onEnd = (_) {
          end();
          if (hasMoved.value) {
            ref.read(analyticsProvider).report(const SkyDragged());
          }
        };
    }

    return IgnorePointer(
      ignoring: !isLandingStationShown,
      child: MouseRegion(
        cursor: isDragging.value
            ? SystemMouseCursors.grabbing
            : SystemMouseCursors.grab,
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            PanGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
                  () => PanGestureRecognizer(
                    supportedDevices: {PointerDeviceKind.mouse},
                  ),
                  handle,
                ),
            HorizontalDragGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<
                  HorizontalDragGestureRecognizer
                >(
                  () => HorizontalDragGestureRecognizer(
                    supportedDevices: {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.stylus,
                      PointerDeviceKind.invertedStylus,
                    },
                  ),
                  handle,
                ),
          },
        ),
      ),
    );
  }
}
