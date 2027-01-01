import 'package:flutter/gestures.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector2;

import '../browser/firefox.dart';
import '../browser/windows_trackpad.dart'
    if (dart.library.js_interop) '../browser/windows_trackpad_web.dart';
import '../debug/debug_panel.dart';
import '../scene/page_scroll.dart';
import '../scene/render/loading/scene_detail.dart';
import '../scene/render/loading/scene_shown.dart';
import '../scene/render/opaque_surface.dart';
import '../scene/scene_view.dart';
import '../scene/shots/cursor_position.dart';
import '../telemetry/page_impressions.dart';
import '../viewport/lifecycle_resumed.dart';
import '../viewport/window_size.dart';
import 'landing.dart';
import 'page_focus_scope.dart';
import 'reading_screen.dart';
import 'smooth_wheel_scroll.dart';
import 'warmup/fades_warm_up.dart';
import 'warmup/laser_eyes_warm_up.dart';
import 'warmup/reading_screen_warm_up.dart';
import 'warmup/speech_box_warm_up.dart';

class SitePage extends HookConsumerWidget {
  const SitePage({super.key});

  static const path = '/';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final window = ref.watch(windowSizeProvider);
    final opaqueSurfaces = useMemoized(OpaqueSurfaceRegistry.new);
    final pageHeight = useValueNotifier<double?>(null);
    final readingScreenKey = useMemoized(GlobalKey.new);
    final impressions = ref.watch(pageImpressionsProvider);
    // Count the page as hidden while the loading notice covers it, or another
    // page, such as SitePrivacyPage: SitePage stays built under that page.
    final isPageVisible =
        ref.watch(isSceneShownProvider(SceneDetail.hole)) &&
        ref.watch(isLifecycleResumedProvider) &&
        (ModalRoute.isCurrentOf(context) ?? true);
    useEffect(() {
      impressions.isPageVisible = isPageVisible;
      return null;
    }, [impressions, isPageVisible]);
    return PageFocusScope(
      // Go back to the Landing. Without this, the next Tab skips the bodies'
      // titles.
      onTabPastEnd: () => ref.read(pageScrollControllerProvider).jumpTo(0),
      child: Scaffold(
        body: _CursorArea(
          child: Stack(
            children: [
              ReadingScreenWarmUp(readingScreenKey: readingScreenKey),
              const FadesWarmUp(),
              if (window.widthClass == .large) ...const [
                LaserEyesWarmUp(),
                SpeechBoxWarmUp(),
              ],
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: window.largeHeight,
                child: SceneView(opaqueSurfaces: opaqueSurfaces),
              ),
              NotificationListener<ScrollMetricsNotification>(
                onNotification: (notification) {
                  if (notification.depth > 0) return false;
                  final metrics = notification.metrics;
                  pageHeight.value =
                      metrics.maxScrollExtent + metrics.viewportDimension;
                  return false;
                },
                child: SingleChildScrollView(
                  controller: ref.watch(pageScrollControllerProvider),
                  child: SmoothWheelScroll(
                    countsQuickEventsAsTrackpad: ref.watch(isFirefoxProvider),
                    isCurrentEventFromTrackpad:
                        isCurrentEventFromWindowsTrackpad,
                    child: Column(
                      children: [
                        const Landing(),
                        RepaintBoundary(
                          child: ReadingScreen(
                            contentKey: readingScreenKey,
                            opaqueSurfaces: opaqueSurfaces,
                            pageHeight: pageHeight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (hasDebugPanel)
                const SafeArea(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: ExcludeFocus(child: DebugPanel()),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reports the mouse cursor's position to the scene.
class _CursorArea extends ConsumerWidget {
  const _CursorArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cursor = ref.watch(cursorPositionProvider);
    return MouseRegion(
      opaque: false,
      onHover: (event) {
        if (event.kind != PointerDeviceKind.mouse) return;
        final size = MediaQuery.sizeOf(context);
        cursor.value = Vector2(
          event.position.dx / size.width,
          event.position.dy / size.height,
        );
      },
      onExit: (_) => cursor.value = null,
      child: child,
    );
  }
}
