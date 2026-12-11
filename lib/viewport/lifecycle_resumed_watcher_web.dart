import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

// Read focus and visibility from the browser, not Flutter's lifecycle state.
// The engine says that the app is resumed at start and when the tab is shown,
// even while another app has focus. It then sends no change when the window
// gets focus.
class LifecycleResumedWatcher {
  LifecycleResumedWatcher({required ValueChanged<bool> onChanged}) {
    void update(web.Event _) => onChanged(isResumed);
    _subscriptions = [
      web.EventStreamProviders.focusEvent.forTarget(web.window).listen(update),
      web.EventStreamProviders.blurEvent.forTarget(web.window).listen(update),
      web.CustomEventProviders.visibilityChangeEvent
          .forTarget(web.document)
          .listen(update),
    ];
  }

  late final List<StreamSubscription<web.Event>> _subscriptions;

  bool get isResumed =>
      web.document.visibilityState == 'visible' && web.document.hasFocus();

  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
  }
}
