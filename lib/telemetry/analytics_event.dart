/// @docImport '../demos/app_demo.dart';
library;

/// An event that the site reports to Umami. Keep its properties few: on
/// Umami Cloud, each property counts toward the monthly limit.
abstract class AnalyticsEvent {
  const AnalyticsEvent();

  String get name;

  Map<String, Object> get properties;
}

final class LinkOpened extends AnalyticsEvent {
  const LinkOpened(this.uri);

  final Uri uri;

  @override
  String get name => 'link';

  @override
  Map<String, Object> get properties => {'url': uri.toString()};
}

enum DemoAction { tap, scroll }

/// The visitor tapped an app demo, or scrolled a list in it.
final class DemoUsed extends AnalyticsEvent {
  const DemoUsed(this.demoId, this.action);

  /// An [AppDemo.id].
  final String demoId;
  final DemoAction action;

  @override
  String get name => 'mock';

  @override
  Map<String, Object> get properties => {'id': demoId, 'action': action.name};
}

/// The visitor dragged on the Landing's sky. Reported once for each drag
/// that moves the pointer, when it ends.
final class SkyDragged extends AnalyticsEvent {
  const SkyDragged();

  @override
  String get name => 'drag';

  @override
  Map<String, Object> get properties => const {};
}
