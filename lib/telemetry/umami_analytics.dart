import 'analytics.dart';
import 'analytics_event.dart';

/// This version lets the app compile off the web, where the tests run. It
/// reports nothing.
class UmamiAnalytics implements Analytics {
  const UmamiAnalytics();

  @override
  void report(AnalyticsEvent event) {}
}
