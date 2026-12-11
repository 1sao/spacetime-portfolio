import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'lifecycle_resumed_watcher.dart'
    if (dart.library.js_interop) 'lifecycle_resumed_watcher_web.dart';

final isLifecycleResumedProvider =
    NotifierProvider<LifecycleResumedNotifier, bool>(
      LifecycleResumedNotifier.new,
    );

/// Whether the app is resumed. On the web, it is while the window has
/// focus and this tab is displayed on screen.
class LifecycleResumedNotifier extends Notifier<bool> {
  @override
  bool build() {
    final watcher = LifecycleResumedWatcher(
      onChanged: (isResumed) => state = isResumed,
    );
    ref.onDispose(watcher.dispose);
    return watcher.isResumed;
  }
}
