import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Off the web, Flutter's lifecycle state tells whether the app is resumed.
class LifecycleResumedWatcher {
  LifecycleResumedWatcher({required ValueChanged<bool> onChanged})
    : _listener = AppLifecycleListener(
        onStateChange: (lifecycleState) =>
            onChanged(lifecycleState == AppLifecycleState.resumed),
      );

  final AppLifecycleListener _listener;

  bool get isResumed =>
      SchedulerBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void dispose() => _listener.dispose();
}
