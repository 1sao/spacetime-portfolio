import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/router.dart';
import 'package:spacetime_portfolio/scene/render/loading/scene_shown.dart';
import 'package:spacetime_portfolio/telemetry/analytics.dart';
import 'package:spacetime_portfolio/telemetry/page_impressions.dart';
import 'package:spacetime_portfolio/ui/site_privacy_page.dart';

import '../pump_app.dart';
import 'fake_analytics.dart';

void main() {
  late FakeAnalytics analytics;

  Future<void> pumpSite(
    WidgetTester tester, {
    bool isResumed = true,
    bool isSceneShown = true,
  }) async {
    analytics = FakeAnalytics();
    await pumpApp(
      tester,
      isLifecycleResumed: isResumed,
      overrides: [
        analyticsProvider.overrideWithValue(analytics),
        isSceneShownProvider.overrideWithBuild((_, _) => isSceneShown),
      ],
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
    await tester.pump(PageImpressions.minSeenTime);
    expect(analytics.shown, [
      {'event': 'section', 'id': 'landing'},
    ]);
  });

  testWidgets('a page in the background reports nothing', (tester) async {
    await pumpSite(tester, isResumed: false);
    await tester.pump(second * 5);
    expect(analytics.shown, isEmpty);
  });

  testWidgets('a page under the loading notice reports nothing', (
    tester,
  ) async {
    await pumpSite(tester, isSceneShown: false);
    await tester.pump(second * 5);
    expect(analytics.shown, isEmpty);
  });

  testWidgets('a drag on the sky reports one drag when it ends', (
    tester,
  ) async {
    await pumpSite(tester);
    final drag = await tester.startGesture(
      const Offset(900, 300),
      kind: PointerDeviceKind.mouse,
    );
    for (var i = 0; i < 5; i++) {
      await drag.moveBy(const Offset(-40, 0));
      await tester.pump();
    }
    await drag.up();
    await tester.pump();
    expect(analytics.shown.where((e) => e['event'] == 'drag'), [
      {'event': 'drag'},
    ]);
  });

  testWidgets('a click on the sky with no move reports no drag', (
    tester,
  ) async {
    await pumpSite(tester);
    final click = await tester.startGesture(
      const Offset(900, 300),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    await click.up();
    await tester.pump();
    expect(analytics.shown.where((e) => e['event'] == 'drag'), isEmpty);
  });

  testWidgets('a scroll to a section reports it, and the time of the part '
      'left', (tester) async {
    await pumpSite(tester);
    await tester.pump(PageImpressions.minSeenTime);
    scrollToEnd(tester);
    await tester.pump(PageImpressions.minSeenTime);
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
    await tester.pump(PageImpressions.minSeenTime);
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

  testWidgets('the Privacy link in the credits reports the link and opens '
      'the privacy page', (tester) async {
    // Keep the app in the background, so that it settles and reports no
    // part of the page.
    await pumpSite(tester, isResumed: false);
    scrollToEnd(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Privacy'));
    // Let the link's platform message, which runs outside fake time, push
    // the route.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(analytics.shown, [
      {'event': 'link', 'url': '${SitePrivacyPage.uri}'},
    ]);
    expect(tester.currentUrl.toString(), '/privacy');
    expect(find.byType(SitePrivacyPage), findsOneWidget);
  });
}
