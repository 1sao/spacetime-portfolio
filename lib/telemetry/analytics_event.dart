/// @docImport '../demos/app_demo.dart';
/// @docImport 'page_impressions.dart';
library;

import '../content/content.dart';

/// An event that the site reports to Umami. Keep its properties few: on
/// Umami Cloud, each property counts toward the monthly limit.
sealed class AnalyticsEvent {
  const AnalyticsEvent();

  String get name;

  Map<String, Object> get properties;
}

/// A part of the page: the Landing or a section.
sealed class PagePart {
  const PagePart();
}

final class LandingPart extends PagePart {
  const LandingPart();
}

final class SectionPart extends PagePart {
  const SectionPart(this.section);

  final SectionId section;

  @override
  bool operator ==(Object other) =>
      other is SectionPart && other.section == section;

  @override
  int get hashCode => section.hashCode;
}

extension on PagePart {
  String get umamiId => switch (this) {
    LandingPart() => 'landing',
    SectionPart(:final section) => section.name,
  };
}

/// The visitor stayed on a part of the page for
/// [PageImpressions.minSeenTime].
final class PartSeen extends AnalyticsEvent {
  const PartSeen(this.part);

  final PagePart part;

  @override
  String get name => 'section';

  @override
  Map<String, Object> get properties => {'id': part.umamiId};
}

/// The visitor left a part of the page, or hid the page, after it was seen.
final class PartTime extends AnalyticsEvent {
  const PartTime(this.part, this.visibleTime);

  final PagePart part;

  /// How long the part showed on the visible page without a break. A later
  /// return to the part reports a new time.
  final Duration visibleTime;

  @override
  String get name => 'section-time';

  @override
  Map<String, Object> get properties => {
    'id': part.umamiId,
    'seconds': (visibleTime.inMilliseconds / 1000).round(),
  };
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
