import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/router.dart';
import 'package:spacetime_portfolio/telemetry/analytics.dart';
import 'package:spacetime_portfolio/telemetry/part_visits.dart';
import 'package:spacetime_portfolio/ui/site_privacy_page.dart';

import '../pump_app.dart';
import 'fake_analytics.dart';

void main() {
  late FakeAnalytics analytics;

  Future<void> pumpSite(WidgetTester tester, {bool isResumed = true}) async {
    analytics = FakeAnalytics();
    await pumpApp(
      tester,
      isLifecycleResumed: isResumed,
      overrides: [analyticsProvider.overrideWithValue(analytics)],
    );
    await tester.pump();
  }

  const second = Duration(seconds: 1);

  /// Scrolls the page to the Credits section, at its end.
  void scrollToEnd(WidgetTester tester) {
    final page = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    page.jumpTo(page.maxScrollExtent);
  }

  testWidgets('the Landing counts as seen after minSeenTime', (tester) async {
    await pumpSite(tester);
    await tester.pump(PartVisits.minSeenTime);
    expect(analytics.shown, [
      {'event': 'section', 'id': 'landing'},
    ]);
  });

  testWidgets('a page in the background reports nothing', (tester) async {
    await pumpSite(tester, isResumed: false);
    await tester.pump(second * 5);
    expect(analytics.shown, isEmpty);
  });

  testWidgets('a scroll to a section reports it, and the time of the part '
      'left', (tester) async {
    await pumpSite(tester);
    await tester.pump(PartVisits.minSeenTime);
    scrollToEnd(tester);
    await tester.pump(PartVisits.minSeenTime);
    expect(analytics.shown.map((e) => (e['event'], e['id'])), [
      ('section', 'landing'),
      ('section-time', 'landing'),
      ('section', 'credits'),
    ]);
  });

  testWidgets('a page over the site stops the time of the part under it', (
    tester,
  ) async {
    await pumpSite(tester);
    scrollToEnd(tester);
    await tester.pump(PartVisits.minSeenTime);
    analytics.events.clear();

    tester.container().read(routerProvider).go(SitePrivacyPage.uri.toString());
    // A resumed app draws every frame, so it never settles.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(analytics.shown.map((e) => (e['event'], e['id'])), [
      ('section-time', 'credits'),
    ]);

    await tester.pump(second * 5);
    expect(analytics.shown, hasLength(1));
  });
}
