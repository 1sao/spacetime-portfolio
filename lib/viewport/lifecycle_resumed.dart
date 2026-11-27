import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final isLifecycleResumedProvider =
    NotifierProvider<LifecycleResumedNotifier, bool>(
      LifecycleResumedNotifier.new,
    );

/// Whether the app is resumed. On the web, it is while the window has
/// focus and this tab is displayed on screen.
class LifecycleResumedNotifier extends Notifier<bool> {
  @override
  bool build() {
    final lifecycle = AppLifecycleListener(
      onStateChange: (lifecycleState) => state = lifecycleState.isResumed,
    );
    ref.onDispose(lifecycle.dispose);
    return SchedulerBinding.instance.lifecycleState.isResumed;
  }
}

extension on AppLifecycleState? {
  // On the web, the state is null until the first change: the page starts
  // resumed, and the engine reports only changes. Tests also start with null.
  bool get isResumed => this == null || this == AppLifecycleState.resumed;
}
