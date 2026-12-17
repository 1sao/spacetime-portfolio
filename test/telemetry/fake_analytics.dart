import 'package:spacetime_portfolio/telemetry/analytics.dart';
import 'package:spacetime_portfolio/telemetry/analytics_event.dart';

/// Keeps the reported events, in order.
class FakeAnalytics implements Analytics {
  final events = <AnalyticsEvent>[];

  /// The events as Umami would show them: the name, under `event`, and the
  /// properties.
  List<Map<String, Object>> get shown => [
    for (final event in events) {'event': event.name, ...event.properties},
  ];

  @override
  void report(AnalyticsEvent event) => events.add(event);
}
