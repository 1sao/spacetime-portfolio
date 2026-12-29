import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/demos/website/site_screenshot_taker.dart';
import 'package:spacetime_portfolio/telemetry/error_reporter.dart';
import 'package:spacetime_portfolio/ui/reading/cv_overview.dart';
import 'package:spacetime_portfolio/ui/reading/icon_link.dart';

import '../../pump_app.dart';
import '../../telemetry/fake_error_reporter.dart';

void main() {
  testWidgets('a CV that does not load is reported once, and leaves the links '
      'and the button', (tester) async {
    final errorReporter = FakeErrorReporter();
    await pumpApp(
      tester,
      overrides: [
        errorReporterProvider.overrideWithValue(errorReporter),
        // Keep the site's screenshot waiting. Without this, it fails outside a
        // browser, and sends its own report.
        siteScreenshotTakerProvider.overrideWithValue(
          ({required maxSide}) => Completer<ui.Image>().future,
        ),
      ],
    );
    // Longer than Riverpod waits before it runs a failed provider again.
    await tester.pump(const Duration(minutes: 1));

    expect(errorReporter.errors, hasLength(1));
    expect(find.byType(CvOverview), findsNothing);
    expect(
      tester.widgetList<IconLink>(find.byType(IconLink)).map((it) => it.label),
      ['Email', 'LinkedIn', 'GitHub', 'Open the full CV'],
    );
  });
}
