import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  PagePart shownPart() {
    final index = script.stationIndexAt(scroll.pageOffset.value);
    if (index == ScrollScript.landingIndex) return const LandingPart();
    // The stations after the Landing show the sections in order.
    return SectionPart(ref.read(sectionsProvider)[index - 1].id);
  }

  final impressions = PageImpressions(
    report: ref.read(analyticsProvider).report,
    elapsed: () => stopwatch.elapsed,
    part: shownPart(),
    // SitePage sets it after it builds.
    isPageVisible: false,
  );
  void showPart() => impressions.part = shownPart();
  scroll.pageOffset.addListener(showPart);
  ref.listen(scrollScriptProvider, (_, next) {
    script = next;
    showPart();
  });
  ref.onDispose(() {
    scroll.pageOffset.removeListener(showPart);
    impressions.reportAndDispose();
  });
  return impressions;
});


/// Reports which part of the page the visitor sees, and for how long.
class PageImpressions {
  PageImpressions({
    required this.report,
    required this._elapsed,
    required this._part,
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

  PagePart _part;
  bool _isPageVisible;
  var _isSeen = false;

  /// The time on [_elapsed] when [_part] started to show on the visible
  /// page, or null while the page is hidden.
  Duration? _shownSince;
  Timer? _seenTimer;

  set part(PagePart part) {
    if (part == _part) return;
    _stop();
    _part = part;
    _isSeen = false;
    _start();
  }

  set isPageVisible(bool isVisible) {
    if (isVisible == _isPageVisible) return;
    _stop();
    _isPageVisible = isVisible;
    _start();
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
        report(PartSeen(_part));
      });
    }
  }

  void _stop() {
    _seenTimer?.cancel();
    _seenTimer = null;
    final shownSince = _shownSince;
    _shownSince = null;
    if (shownSince != null && _isSeen) {
      report(PartTime(_part, _elapsed() - shownSince));
    }
  }
}
