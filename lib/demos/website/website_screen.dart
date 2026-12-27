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
import 'has_site_copy_failed.dart';
import 'is_partly_in_view.dart';
import 'site_copier.dart';

/// Shows a copy of the whole site, and renews it while the visitor can see it.
/// With reduced motion, renews it only when the page comes to rest or the
/// window changes its size.
class WebsiteScreen extends HookConsumerWidget {
  const WebsiteScreen({super.key});

  static const _maxCopySide = 1280;
  static const _fadeTime = Duration(milliseconds: 200);
  static const _intervalAtRest = Duration(milliseconds: 500);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = useState<ui.Image?>(null);
    final oldCopy = useState<ui.Image?>(null);
    final fade = useAnimationController(duration: _fadeTime, initialValue: 1);

    void removeOldCopy() {
      oldCopy.value?.dispose();
      oldCopy.value = null;
    }

    useEffect(() {
      fade.addStatusListener((status) {
        if (status.isCompleted) removeOldCopy();
      });
      return () {
        copy.value?.dispose();
        oldCopy.value?.dispose();
      };
    }, const []);
    final isCopying = useRef(false);

    Future<void> takeCopy({bool hasFade = false}) async {
      if (isCopying.value) return;
      isCopying.value = true;
      try {
        final copySite = ref.read(siteCopierProvider);
        final newCopy = await Future.sync(
          () => copySite(maxSide: _maxCopySide),
        );
        if (!context.mounted) return newCopy.dispose();
        removeOldCopy();
        oldCopy.value = copy.value;
        copy.value = newCopy;
        if (hasFade) {
          unawaited(fade.forward(from: 0));
        } else {
          fade.value = 1;
          removeOldCopy();
        }
      } on Object catch (error, stackTrace) {
        if (!context.mounted) return;
        ref.read(hasSiteCopyFailedProvider.notifier).fail(error, stackTrace);
      } finally {
        isCopying.value = false;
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
      // Take the first copy before the visitor gets here. Without this, a
      // failure removes the demo while the visitor looks at it.
      if (isVisible || copy.value == null) unawaited(takeCopy());
      return null;
    }, [isVisible]);
    useEffect(() {
      if (!isVisible || !isPageStill) return null;
      final isPausedInScroll = intervalWhileScrolling == null;
      unawaited(takeCopy(hasFade: isPausedInScroll && !isMotionReduced));
      return null;
    }, [isVisible, isPageStill, isMotionReduced ? windowSize : null]);
    useEffect(() {
      if (!isVisible || isMotionReduced || interval == null) return null;
      return Timer.periodic(interval, (_) => takeCopy()).cancel;
    }, [isVisible, isMotionReduced, interval]);

    return Stack(
      fit: .expand,
      children: [
        RawImage(image: oldCopy.value, fit: .cover, filterQuality: .medium),
        RawImage(
          image: copy.value,
          opacity: fade,
          fit: .cover,
          filterQuality: .medium,
        ),
      ],
    );
  }

  /// The time between two copies during a scroll, or null for no copies. Copy
  /// often, so that the tablet keeps up with the page. On phones and tablets,
  /// and in Firefox and Safari, stop instead, because a copy can delay the
  /// scroll's frames.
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
