import 'package:flutter/gestures.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector2;

import '../browser/firefox.dart';
import '../debug/debug_panel.dart';
import '../providers.dart';
import '../scene/framing/scroll_script_provider.dart';
import '../scene/page_scroll.dart';
import '../scene/render/opaque_surface.dart';
import '../scene/scene_view.dart';
import '../scene/shots/cursor_position.dart';
import '../space/scroll/scroll_script.dart';
import '../telemetry/analytics.dart';
import '../telemetry/analytics_event.dart';
import '../telemetry/part_visits.dart';
import '../viewport/lifecycle_resumed.dart';
import '../viewport/window_size.dart';
import 'landing.dart';
import 'reading_screen.dart';
import 'smooth_wheel_scroll.dart';

class SitePage extends HookConsumerWidget {
  const SitePage({super.key});

  static const path = '/';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final window = ref.watch(windowSizeProvider);
    final opaqueSurfaces = useMemoized(OpaqueSurfaceRegistry.new);
    final pageHeight = useValueNotifier<double?>(null);
    final visits = ref.watch(_partVisitsProvider);
    // Count the page as hidden while another page, such as SitePrivacyPage,
    // covers it: SitePage stays built under that page.
    final isPageVisible =
        ref.watch(isLifecycleResumedProvider) &&
        (ModalRoute.isCurrentOf(context) ?? true);
    useEffect(() {
      visits.isPageVisible = isPageVisible;
      return null;
    }, [visits, isPageVisible]);
    return Scaffold(
      body: _CursorArea(
        child: Stack(
          children: [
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
                  isTrackpadReportedAsMouse: ref.watch(isFirefoxProvider),
                  child: Column(
                    children: [
                      const Landing(),
                      ReadingScreen(
                        opaqueSurfaces: opaqueSurfaces,
                        pageHeight: pageHeight,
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
    );
  }
}

final _partVisitsProvider = Provider<PartVisits>((ref) {
  final scroll = ref.watch(pageScrollControllerProvider);
  final stopwatch = Stopwatch()..start();

  // Listen to the script, not watch it, so that one PartVisits keeps
  // counting when the script changes.
  var script = ref.read(scrollScriptProvider);
  PagePart partShown() {
    final index = script.stationIndexAt(scroll.pageOffset.value);
    if (index == ScrollScript.landingIndex) return const LandingPart();
    // The stations after the Landing show the sections in order.
    return SectionPart(ref.read(sectionsProvider)[index - 1].id);
  }

  final visits = PartVisits(
    report: ref.read(analyticsProvider).report,
    elapsed: () => stopwatch.elapsed,
    part: partShown(),
    // SitePage sets it after it builds.
    isPageVisible: false,
  );
  void showPart() => visits.part = partShown();
  scroll.pageOffset.addListener(showPart);
  ref.listen(scrollScriptProvider, (_, next) {
    script = next;
    showPart();
  });
  ref.onDispose(() {
    scroll.pageOffset.removeListener(showPart);
    visits.reportAndDispose();
  });
  return visits;
});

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
