import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/ui/reading/body_text.dart';
import 'package:spacetime_portfolio/ui/reading/link_span.dart';
import 'package:spacetime_portfolio/ui/theme.dart';

import '../../matchers.dart';
import '../../site_fonts.dart';

void main() {
  setUpAll(loadSiteFonts);

  testWidgets('a link in a paragraph is twice as tall at twice the browser '
      'font size', (tester) async {
    Future<double> linkHeightAt(double textScale) async {
      await _pump(tester, textScale: textScale);
      return tester.getRect(find.text('a link')).height;
    }

    expect(await linkHeightAt(2), nearlyEquals(2 * await linkHeightAt(1)));
  });

  testWidgets('the punctuation after a link stays on its line at every '
      'width', (tester) async {
    for (var width = 60.0; width <= 240; width++) {
      await _pump(tester, width: width);
      expect(
        tester.getRect(find.text('.')).top,
        nearlyEquals(tester.getRect(find.text('a link')).top),
        reason: 'at $width px',
      );
    }
  });
}

Future<void> _pump(
  WidgetTester tester, {
  double textScale = 1,
  double width = 400,
}) => tester.pumpWidget(
  ProviderScope(
    child: MediaQuery(
      data: MediaQueryData(textScaler: .linear(textScale)),
      child: Directionality(
        textDirection: .ltr,
        child: Theme(
          data: siteTheme(.large),
          child: Center(
            child: SizedBox(
              width: width,
              child: BodyText.rich([
                const TextSpan(text: 'Text with '),
                LinkSpan(
                  'a link',
                  uri: Uri.parse('https://example.com'),
                  punctuation: '.',
                ),
                const TextSpan(text: ' More text.'),
              ]),
            ),
          ),
        ),
      ),
    ),
  ),
);
