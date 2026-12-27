import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../browser/firefox.dart';
import '../../browser/web_kit.dart';
import '../../scene/page_scroll.dart';
import '../../utils/still_value.dart';
import '../../viewport/lifecycle_resumed.dart';
import '../../viewport/motion.dart';
import '../../viewport/window_size.dart';
import 'has_site_screenshot_failed.dart';
import 'is_partly_in_view.dart';
import 'site_screenshot_taker.dart';

/// Shows a screenshot of the whole site, and renews it while the visitor can
/// see it. With reduced motion, renews it only when the page comes to rest or
/// the window changes its size.
class WebsiteScreen extends HookConsumerWidget {
  const WebsiteScreen({super.key});

  static const _maxScreenshotSide = 1280;
  static const _fadeTime = Duration(milliseconds: 200);
  static const _intervalAtRest = Duration(milliseconds: 500);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenshot = useState<ui.Image?>(null);
    final oldScreenshot = useState<ui.Image?>(null);
    final fade = useAnimationController(duration: _fadeTime, initialValue: 1);

    void removeOldScreenshot() {
      oldScreenshot.value?.dispose();
      oldScreenshot.value = null;
    }

    useEffect(() {
      fade.addStatusListener((status) {
        if (status.isCompleted) removeOldScreenshot();
      });
      return () {
        screenshot.value?.dispose();
        oldScreenshot.value?.dispose();
      };
    }, const []);
    final isTakingScreenshot = useRef(false);

    Future<void> takeScreenshot({bool hasFade = false}) async {
      if (isTakingScreenshot.value) return;
      isTakingScreenshot.value = true;
      try {
        final takeSiteScreenshot = ref.read(siteScreenshotTakerProvider);
        final newScreenshot = await takeSiteScreenshot(
          maxSide: _maxScreenshotSide,
        );
        if (!context.mounted) return newScreenshot.dispose();
        removeOldScreenshot();
        oldScreenshot.value = screenshot.value;
        screenshot.value = newScreenshot;
        if (hasFade) {
          unawaited(fade.forward(from: 0));
        } else {
          fade.value = 1;
          removeOldScreenshot();
        }
      } on Object catch (error, stackTrace) {
        if (!context.mounted) return;
        ref
            .read(hasSiteScreenshotFailedProvider.notifier)
            .fail(error, stackTrace);
      } finally {
        isTakingScreenshot.value = false;
      }
    }

    final isVisible =
        useIsPartlyInView(ref) &&
        ref.watch(isLifecycleResumedProvider) &&
        (ModalRoute.isCurrentOf(context) ?? true);
    final isMotionReduced = ref.watch(isMotionReducedProvider);
    final windowSize = ref.watch(windowSizeProvider);
    final isPageStill = _useIsPageStill(ref);
    final intervalWhileScrolling = _intervalWhileScrolling(
      isFirefoxOrWebKit:
          ref.watch(isFirefoxProvider) || ref.watch(isWebKitProvider),
    );
    final interval = isPageStill ? _intervalAtRest : intervalWhileScrolling;
    useEffect(() {
      // Take the first screenshot before the visitor gets here. Without this, a
      // failure removes the demo while the visitor looks at it.
      if (isVisible || screenshot.value == null) unawaited(takeScreenshot());
      return null;
    }, [isVisible]);
    useEffect(() {
      if (!isVisible || !isPageStill) return null;
      final isPausedInScroll = intervalWhileScrolling == null;
      unawaited(takeScreenshot(hasFade: isPausedInScroll && !isMotionReduced));
      return null;
    }, [isVisible, isPageStill, isMotionReduced ? windowSize : null]);
    useEffect(() {
      if (!isVisible || isMotionReduced || interval == null) return null;
      return Timer.periodic(interval, (_) => takeScreenshot()).cancel;
    }, [isVisible, isMotionReduced, interval]);

    return Stack(
      fit: .expand,
      children: [
        RawImage(
          image: oldScreenshot.value,
          fit: .cover,
          filterQuality: .medium,
        ),
        RawImage(
          image: screenshot.value,
          opacity: fade,
          fit: .cover,
          filterQuality: .medium,
        ),
      ],
    );
  }

  /// The time between two screenshots during a scroll, or null for none. Take
  /// them often, so that the tablet keeps up with the page. On phones and
  /// tablets, and in Firefox and Safari, stop instead, because a screenshot can
  /// delay the scroll's frames.
  static Duration? _intervalWhileScrolling({required bool isFirefoxOrWebKit}) =>
      switch (defaultTargetPlatform) {
        .android || .iOS => null,
        _ when isFirefoxOrWebKit => null,
        _ => const Duration(milliseconds: 100),
      };
}

bool _useIsPageStill(WidgetRef ref) {
  final pageOffset = ref.watch(pageScrollControllerProvider).pageOffset;
  final isStill = useMemoized(
    () => pageOffset.stillFor(const Duration(milliseconds: 200)),
    [pageOffset],
  );
  useEffect(() => isStill.dispose, [isStill]);
  return useValueListenable(isStill);
}
