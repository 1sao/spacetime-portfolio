import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/content/content.dart';
import 'package:spacetime_portfolio/telemetry/analytics_event.dart';
import 'package:spacetime_portfolio/telemetry/page_impressions.dart';

import 'fake_analytics.dart';

void main() {
  late FakeAnalytics analytics;
  late Duration now;
  late PageImpressions impressions;

  /// Starts on the Landing, with the page visible or not.
  void start({bool isPageVisible = true}) {
    analytics = FakeAnalytics();
    now = Duration.zero;
    impressions = PageImpressions(
      report: analytics.report,
      elapsed: () => now,
      part: const LandingPart(),
      isPageVisible: isPageVisible,
    );
  }

  /// Moves the clock and fires the timers that are due.
  Future<void> wait(WidgetTester tester, Duration duration) async {
    now += duration;
    await tester.pump(duration);
  }

  const second = Duration(seconds: 1);
  const minSeenTime = PageImpressions.minSeenTime;

  testWidgets('a part counts as seen after minSeenTime', (tester) async {
    start();
    await wait(tester, minSeenTime - const Duration(milliseconds: 1));
    expect(analytics.shown, isEmpty);

    await wait(tester, const Duration(milliseconds: 1));
    expect(analytics.shown, [
      {'event': 'section', 'id': 'landing'},
    ]);
    impressions.reportAndDispose();
  });

  testWidgets('a part left before minSeenTime is neither seen nor timed', (
    tester,
  ) async {
    start();
    await wait(tester, minSeenTime ~/ 2);
    impressions.part = const SectionPart(SectionId.work);
    await wait(tester, minSeenTime ~/ 2);
    expect(analytics.shown, isEmpty);
    impressions.reportAndDispose();
  });

  testWidgets('leaving a seen part reports its time, rounded to seconds', (
    tester,
  ) async {
    start();
    await wait(tester, const Duration(milliseconds: 4600));
    impressions.part = const SectionPart(SectionId.work);
    expect(analytics.shown, [
      {'event': 'section', 'id': 'landing'},
      {'event': 'section-time', 'id': 'landing', 'seconds': 5},
    ]);
    impressions.reportAndDispose();
  });

  testWidgets('a part shown again after the page hid reports a new time, '
      'and is not seen again', (tester) async {
    start();
    await wait(tester, second * 2);
    impressions.isPageVisible = false;
    await wait(tester, second * 60);
    impressions.isPageVisible = true;
    await wait(tester, second * 3);
    impressions.reportAndDispose();

    expect(analytics.events, [
      isA<PartSeen>(),
      isA<PartTime>().having((e) => e.visibleTime, 'visibleTime', second * 2),
      isA<PartTime>().having((e) => e.visibleTime, 'visibleTime', second * 3),
    ]);
  });

  testWidgets('a hidden page reports nothing', (tester) async {
    start(isPageVisible: false);
    await wait(tester, second * 5);
    impressions.part = const SectionPart(SectionId.work);
    await wait(tester, second * 5);
    impressions.reportAndDispose();
    expect(analytics.shown, isEmpty);
  });

  testWidgets('the time that a part must show to be seen leaves out the '
      'time the page was hidden', (tester) async {
    start();
    await wait(tester, minSeenTime ~/ 2);
    impressions.isPageVisible = false;
    await wait(tester, second * 5);
    impressions.isPageVisible = true;
    await wait(tester, minSeenTime ~/ 2);
    expect(analytics.shown, isEmpty);
    await wait(tester, minSeenTime ~/ 2);
    expect(analytics.shown, [
      {'event': 'section', 'id': 'landing'},
    ]);
    impressions.reportAndDispose();
  });

  testWidgets('reportAndDispose reports the time of the part that shows', (
    tester,
  ) async {
    start();
    await wait(tester, second * 2);
    impressions.reportAndDispose();
    expect(analytics.shown.last, {
      'event': 'section-time',
      'id': 'landing',
      'seconds': 2,
    });
  });
}
