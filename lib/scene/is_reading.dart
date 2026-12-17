import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../space/combined_value.dart';
import '../space/still_value.dart';
import 'framing/scroll_script_provider.dart';
import 'page_scroll.dart';

/// Whether the visitor reads a section: the page shows no Landing and has not
/// scrolled for a moment. The camera's sway and the bodies' spin stop then, and
/// the stars twinkle slower.
final isReadingProvider = Provider.autoDispose<ValueListenable<bool>>((ref) {
  final pageOffset = ref.watch(pageScrollControllerProvider).pageOffset;
  final isPageStill = pageOffset.stillFor(const Duration(milliseconds: 800));
  bool isOnLanding() => ref
      .read(scrollScriptProvider)
      .shotAt(pageOffset.value, spinDrift: 0)
      .station
      .isLanding;
  final isReading = isPageStill.map((isStill) => isStill && !isOnLanding());
  ref.onDispose(() {
    isReading.dispose();
    isPageStill.dispose();
  });
  return isReading;
});
