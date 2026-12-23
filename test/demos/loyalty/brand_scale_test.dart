import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/demos/loyalty/brand_scale.dart';
import 'package:spacetime_portfolio/demos/loyalty/loyalty_brand.dart';
import 'package:spacetime_portfolio/demos/loyalty/shown_brand.dart';
import 'package:spacetime_portfolio/ui/theme.dart';

import '../../site_fonts.dart';

void main() {
  setUpAll(loadSiteFonts);

  for (final textScale in [1.0, 2.0]) {
    testWidgets("with text at ${textScale}x, a tap on a brand's mark or on "
        'either end of its name picks the brand', (tester) async {
      await _pumpBrandScale(tester, textScale: textScale);
      final scale = tester.getRect(find.byType(BrandScale));

      for (final (index, brand) in LoyaltyBrand.values.indexed) {
        final name = tester.getRect(find.text(brand.shortName)).deflate(1);
        final markX = scale.left + scale.width * (index + 1) / 4;
        for (final point in [
          name.centerLeft,
          name.centerRight,
          Offset(markX, scale.center.dy),
        ]) {
          tester.brand = LoyaltyBrand.values.firstWhere((b) => b != brand);
          await tester.pumpAndSettle();
          await tester.tapAt(point);
          await tester.pumpAndSettle();
          expect(tester.brand, brand);
        }
      }
    });
  }

  testWidgets('with large text, a screen reader reads the brands from left to '
      'right', (tester) async {
    await _pumpBrandScale(tester, textScale: 2);

    expect(
      tester.semantics.simulatedAccessibilityTraversal().map(
        (node) => node.label,
      ),
      containsAllInOrder([
        for (final brand in LoyaltyBrand.values) brand.fullName,
      ]),
    );
  });

  testWidgets('with large text, the arrow keys go through the brands from '
      'left to right', (tester) async {
    await _pumpBrandScale(tester, textScale: 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    final brands = <LoyaltyBrand>[];
    for (var i = 0; i < 3; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      brands.add(tester.brand);
    }

    expect(brands, const [
      LoyaltyBrand.sagittarius,
      LoyaltyBrand.orion,
      LoyaltyBrand.marineris,
    ]);
  });
}

const _narrowestDemoPhoneWidth = 266.0;

Future<void> _pumpBrandScale(WidgetTester tester, {double textScale = 1}) =>
    tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: siteTheme(.compact),
          home: MediaQuery(
            data: MediaQueryData(textScaler: .linear(textScale)),
            child: const Center(
              child: SizedBox(
                width: _narrowestDemoPhoneWidth,
                child: BrandScale(),
              ),
            ),
          ),
        ),
      ),
    );

extension on WidgetTester {
  ShownBrandNotifier get _notifier =>
      ProviderScope.containerOf(element(find.byType(BrandScale)))
          .read(shownBrandProvider.notifier);

  LoyaltyBrand get brand => _notifier.state;
  set brand(LoyaltyBrand brand) => _notifier.brand = brand;
}
