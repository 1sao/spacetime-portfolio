import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../content/content.dart';
import '../providers.dart';
import '../scene/framing/scroll_script_provider.dart';
import '../scene/page_scroll.dart';
import '../space/scroll/scroll_script.dart';
import 'analytics.dart';
import 'analytics_event.dart';

final pageImpressionsProvider = Provider<PageImpressions>((ref) {
  final scroll = ref.watch(pageScrollControllerProvider);
  final stopwatch = Stopwatch()..start();

  // Listen to the script, not watch it, so that one PageImpressions keeps
  // counting when the script changes.
  var script = ref.read(scrollScriptProvider);
  int shownStation() => script.stationIndexAt(scroll.pageOffset.value);

  final impressions = PageImpressions(
    report: ref.read(analyticsProvider).report,
    elapsed: () => stopwatch.elapsed,
    sections: ref.read(sectionsProvider),
    stationIndex: shownStation(),
    // SitePage sets it after it builds.
    isPageVisible: false,
  );
  void showStation() => impressions.stationIndex = shownStation();
  scroll.pageOffset.addListener(showStation);
  ref.listen(scrollScriptProvider, (_, next) {
    script = next;
    showStation();
  });
  ref.onDispose(() {
    scroll.pageOffset.removeListener(showStation);
    impressions.reportAndDispose();
  });
  return impressions;
});

/// Reports which part of the page the visitor sees, and for how long.
class PageImpressions {
  PageImpressions({
    required this.report,
    required this._elapsed,
    required this._sections,
    required this._stationIndex,
    required this._isPageVisible,
  }) {
    _start();
  }

  /// The time that a part must show without a break, while the page is
  /// visible, to count as seen. A fast scroll past a part does not count.
  static const minSeenTime = Duration(seconds: 1);

  final void Function(AnalyticsEvent event) report;

  /// A clock that only runs forward.
  final Duration Function() _elapsed;

  /// In page order.
  final List<Section> _sections;

  /// The index in [ScrollScript.stations] of the station that the page
  /// shows.
  int _stationIndex;
  bool _isPageVisible;
  var _isSeen = false;

  /// The time on [_elapsed] when [_shownPart] started to show on the
  /// visible page, or null while the page is hidden.
  Duration? _shownSince;
  Timer? _seenTimer;

  set stationIndex(int index) {
    if (index == _stationIndex) return;
    _stop();
    _stationIndex = index;
    _isSeen = false;
    _start();
  }

  set isPageVisible(bool isVisible) {
    if (isVisible == _isPageVisible) return;
    _stop();
    _isPageVisible = isVisible;
    _start();
  }

  _PagePart get _shownPart {
    if (_stationIndex == ScrollScript.landingIndex) return const _LandingPart();
    // The stations after the Landing show the sections in order.
    return _SectionPart(_sections[_stationIndex - 1].id);
  }

  /// Reports [PartTime] for the part that shows, if it was seen and the page
  /// is visible, and stops reporting.
  void reportAndDispose() => _stop();

  void _start() {
    if (!_isPageVisible) return;
    _shownSince = _elapsed();
    if (!_isSeen) {
      _seenTimer = Timer(minSeenTime, () {
        _isSeen = true;
        report(PartSeen._(_shownPart));
      });
    }
  }

  void _stop() {
    _seenTimer?.cancel();
    _seenTimer = null;
    final shownSince = _shownSince;
    _shownSince = null;
    if (shownSince != null && _isSeen) {
      report(PartTime._(_shownPart, _elapsed() - shownSince));
    }
  }
}

/// A part of the page: the Landing or a section.
sealed class _PagePart {
  const _PagePart();

  String get umamiId => switch (this) {
    _LandingPart() => 'landing',
    _SectionPart(:final section) => section.name,
  };
}

final class _LandingPart extends _PagePart {
  const _LandingPart();
}

final class _SectionPart extends _PagePart {
  const _SectionPart(this.section);

  final SectionId section;
}

/// The visitor stayed on a part of the page for
/// [PageImpressions.minSeenTime].
final class PartSeen extends AnalyticsEvent {
  const PartSeen._(this._part);

  final _PagePart _part;

  @override
  String get name => 'section';

  @override
  Map<String, Object> get properties => {'id': _part.umamiId};
}

/// The visitor left a part of the page, or hid the page, after it was seen.
final class PartTime extends AnalyticsEvent {
  const PartTime._(this._part, this.visibleTime);

  final _PagePart _part;

  /// How long the part showed on the visible page without a break. A later
  /// return to the part reports a new time.
  final Duration visibleTime;

  @override
  String get name => 'section-time';

  @override
  Map<String, Object> get properties => {
    'id': _part.umamiId,
    'seconds': (visibleTime.inMilliseconds / 1000).round(),
  };
}
