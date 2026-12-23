import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/demos/loyalty/brand_logo.dart';
import 'package:spacetime_portfolio/demos/loyalty/loyalty_brand.dart';
import 'package:spacetime_portfolio/demos/loyalty/shown_brand.dart';

import 'pump_loyalty_screen.dart';

void main() {
  testWidgets('with reduced motion, a new brand shows at once', (tester) async {
    await pumpLoyaltyScreen(tester, hasBeenSeen: true, isMotionReduced: true);
    expect(find.text('marineris co-op'), findsOneWidget);

    tester.brand = .orion;
    await tester.pump();

    expect(find.text('marineris co-op'), findsNothing);
    expect(find.text('Orion Pantry'), findsOneWidget);
    expect(
      ColorScheme.of(tester.element(find.byType(BrandLogo))),
      LoyaltyBrand.orion.style.colors,
    );
  });

  testWidgets('quick brand changes leave no gap in the logo', (tester) async {
    await pumpLoyaltyScreen(tester, hasBeenSeen: true);
    await tester.pumpAndSettle();
    final logo = find.byType(BrandLogo);
    final sweeps = find.descendant(of: logo, matching: find.byType(ClipRect));

    for (final brand in const [
      LoyaltyBrand.sagittarius,
      LoyaltyBrand.orion,
      LoyaltyBrand.marineris,
    ]) {
      tester.brand = brand;
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 20));
        final widestSweep = [
          for (final sweep in sweeps.evaluate()) sweep.size!.width,
        ].reduce(math.max);
        expect(widestSweep, tester.getSize(logo).width);
      }
    }
    await tester.pumpAndSettle();
    expect(sweeps, findsOneWidget);
  });

  testWidgets('during a brand change, no text jumps in weight or spacing', (
    tester,
  ) async {
    await pumpLoyaltyScreen(tester, hasBeenSeen: true);
    await tester.pumpAndSettle();

    for (final brand in const [
      LoyaltyBrand.sagittarius,
      LoyaltyBrand.orion,
      LoyaltyBrand.marineris,
    ]) {
      tester.brand = brand;
      var last = tester.textLooks;
      for (var frame = 0; frame < 80; frame++) {
        await tester.pump(const Duration(milliseconds: 10));
        final now = tester.textLooks;
        for (final text in now.keys.where(last.containsKey)) {
          final reason = '"$text" on the way to $brand';
          expect(
            now[text]!.weight,
            closeTo(last[text]!.weight, 40),
            reason: reason,
          );
          expect(
            now[text]!.letterSpacing,
            closeTo(last[text]!.letterSpacing, 0.08),
            reason: reason,
          );
        }
        last = now;
      }
    }
  });
}

extension on WidgetTester {
  Map<String, ({int weight, double letterSpacing})> get textLooks => {
    for (final RichText(:text) in widgetList<RichText>(find.byType(RichText)))
      text.toPlainText(): (
        weight: text.style?.fontWeight?.value ?? FontWeight.normal.value,
        letterSpacing: text.style?.letterSpacing ?? 0,
      ),
  };

  set brand(LoyaltyBrand brand) =>
      ProviderScope.containerOf(element(find.byType(BrandLogo)))
              .read(shownBrandProvider.notifier)
              .brand =
          brand;
}
