import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/router.dart';
import 'package:spacetime_portfolio/ui/site_license_page.dart';
import 'package:spacetime_portfolio/ui/site_page.dart';

import 'pump_app.dart';

void main() {
  testWidgets('a section fragment stays in the URL', (tester) async {
    await pumpApp(tester, firstUrl: '/#work');
    expect(tester.currentUrl.toString(), '/#work');
  });

  testWidgets(
    "the license page opens at its path, and goes back to the site's page",
    (tester) async {
      await pumpApp(tester, firstUrl: '/licenses');
      expect(tester.currentUrl.toString(), '/licenses');

      tester.container().read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(tester.currentUrl.toString(), '/');
      expect(find.byType(SitePage), findsOneWidget);
    },
  );

  testWidgets(
    "the privacy page opens at its path, and goes back to the site's page",
    (tester) async {
      await pumpApp(tester, firstUrl: '/privacy');
      expect(tester.currentUrl.toString(), '/privacy');
      expect(find.text('Privacy'), findsOneWidget);

      tester.container().read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(tester.currentUrl.toString(), '/');
      expect(find.byType(SitePage), findsOneWidget);
    },
  );

  testWidgets("the site's page stays built under the license page", (
    tester,
  ) async {
    await pumpApp(tester);
    final sitePage = tester.element(find.byType(SitePage));
    final router = tester.container().read(routerProvider);

    router.go(SiteLicensePage.uri.toString());
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(SitePage)), same(sitePage));
  });

  testWidgets('any other path goes to the page, and keeps its fragment', (
    tester,
  ) async {
    await pumpApp(tester, firstUrl: '/nope/deeper?a=1#work');
    expect(tester.currentUrl.toString(), '/#work');
  });
}
