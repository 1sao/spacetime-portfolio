import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/combined_value.dart';
import '../utils/still_value.dart';
import 'framing/scroll_script_provider.dart';
import 'page_scroll.dart';
import 'ref_value_listenable.dart';

/// Whether the visitor reads a section: the page shows no Landing and has not
/// scrolled for a moment. The scene should not distract the visitor then.
final isVisitorReadingProvider = Provider.autoDispose<ValueListenable<bool>>((
  ref,
) {
  final pageOffset = ref.watch(pageScrollControllerProvider).pageOffset;
  final script = ref.valueListenable(scrollScriptProvider);
  final isPageStill = pageOffset.stillFor(const Duration(milliseconds: 800));
  final isVisitorReading = combine2(
    isPageStill,
    script,
    (isStill, script) => isStill && !script.isLandingAt(pageOffset.value),
  );
  ref.onDispose(() {
    isVisitorReading.dispose();
    isPageStill.dispose();
  });
  return isVisitorReading;
});
