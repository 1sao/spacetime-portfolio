import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../space/combined_value.dart';
import '../space/still_value.dart';
import 'framing/scroll_script_provider.dart';
import 'page_scroll.dart';
import 'ref_value_listenable.dart';

/// Whether the visitor reads a section: the page shows no Landing and has not
/// scrolled for a moment. The camera's sway and the bodies' spin stop then, and
/// the stars twinkle slower.
final isReadingProvider = Provider.autoDispose<ValueListenable<bool>>((ref) {
  final pageOffset = ref.watch(pageScrollControllerProvider).pageOffset;
  final script = ref.valueListenable(scrollScriptProvider);
  final isPageStill = pageOffset.stillFor(const Duration(milliseconds: 800));
  final isReading = combine2(
    isPageStill,
    script,
    (isStill, script) => isStill && !script.isLandingAt(pageOffset.value),
  );
  ref.onDispose(() {
    isReading.dispose();
    isPageStill.dispose();
  });
  return isReading;
});
