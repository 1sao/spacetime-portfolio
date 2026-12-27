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
import 'is_partly_in_view.dart';
import 'site_screenshot.dart';

/// Shows a screenshot of the whole site, and renews it while the visitor can
/// see it. With reduced motion, renews it only when the page comes to rest or
/// the window changes its size.
class WebsiteScreen extends HookConsumerWidget {
  const WebsiteScreen({super.key});

  static const _fadeTime = Duration(milliseconds: 200);
  static const _intervalAtRest = Duration(milliseconds: 500);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenshot = ref.watch(siteScreenshotProvider).value;
    final renewScreenshot = ref.watch(siteScreenshotProvider.notifier).renew;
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
      return () => oldScreenshot.value?.dispose();
    }, const []);

    Future<void> renewWithFade() async {
      final old = screenshot?.clone();
      await renewScreenshot();
      if (!context.mounted) return old?.dispose();
      removeOldScreenshot();
      oldScreenshot.value = old;
      unawaited(fade.forward(from: 0));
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
      if (isVisible) unawaited(renewScreenshot());
      return null;
    }, [isVisible]);
    useEffect(() {
      if (!isVisible || !isPageStill) return null;
      final isPausedInScroll = intervalWhileScrolling == null;
      final hasFade = isPausedInScroll && !isMotionReduced;
      unawaited(hasFade ? renewWithFade() : renewScreenshot());
      return null;
    }, [isVisible, isPageStill, isMotionReduced ? windowSize : null]);
    useEffect(() {
      if (!isVisible || isMotionReduced || interval == null) return null;
      return Timer.periodic(interval, (_) => renewScreenshot()).cancel;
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
          image: screenshot,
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
