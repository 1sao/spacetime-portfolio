import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analytics_event.dart';
import 'umami_analytics.dart'
    if (dart.library.js_interop) 'umami_analytics_web.dart';

final analyticsProvider = Provider<Analytics>((ref) => const UmamiAnalytics());

/// Reports what the visitor does.
abstract interface class Analytics {
  void report(AnalyticsEvent event);
}
