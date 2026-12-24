import 'package:flutter/gestures.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/shots/landing_drag_shot_decorator_provider.dart';
import '../telemetry/analytics.dart';
import '../telemetry/analytics_event.dart';
import '../viewport/lifecycle_resumed.dart';
import '../viewport/window_size.dart';
import 'body_titles/body_titles.dart';
import 'hooks.dart';

class Landing extends ConsumerWidget {
  const Landing({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SizedBox(
    height: ref.watch(windowSizeProvider).landingHeight,
    child: const Stack(
      children: [
        Positioned.fill(child: _DragArea()),
        Positioned.fill(child: BodyTitles()),
      ],
    ),
  );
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
