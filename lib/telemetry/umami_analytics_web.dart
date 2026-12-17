import 'dart:js_interop';

import 'analytics.dart';
import 'analytics_event.dart';

/// Sends events through Umami's tracker, if it has loaded.
class UmamiAnalytics implements Analytics {
  const UmamiAnalytics();

  @override
  void report(AnalyticsEvent event) {
    try {
      _umami?.track(event.name, event.properties.jsify());
    } on Object {
      // Drop the event if the tracker throws, so that analytics never breaks
      // what the visitor does.
    }
  }
}

@JS('umami')
external _Umami? get _umami;

extension type _Umami._(JSObject _) implements JSObject {
  external void track(String name, JSAny? properties);
}
