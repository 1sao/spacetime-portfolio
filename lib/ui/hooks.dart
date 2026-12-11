import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../scene/framing/scroll_script_provider.dart';
import '../scene/page_scroll.dart';

/// Whether the scene shows the Landing's station, or is on its way to it.
/// The widget rebuilds only when the answer changes.
bool useIsLandingStationShown(WidgetRef ref) {
  final scroll = ref.watch(pageScrollControllerProvider);
  final landingEnd = ref.watch(
    scrollScriptProvider.select((script) => script.landingEndScrollOffset),
  );
  final changes = useMemoized(
    () => Listenable.merge([scroll.pageOffset, scroll.pendingDestination]),
    [scroll],
  );
  return useListenableSelector(
    changes,
    () => scroll.pageOffset.value <= landingEnd,
  );
}
