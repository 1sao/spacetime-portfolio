import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/content/site_content.dart';
import 'package:spacetime_portfolio/telemetry/error_reporter.dart';
import 'package:spacetime_portfolio/ui/reading/portrait.dart';
import 'package:spacetime_portfolio/ui/reading/portrait_images.dart';
import 'package:spacetime_portfolio/ui/sections/about_section.dart';
import 'package:spacetime_portfolio/ui/theme.dart';

import '../../pump_app.dart';
import '../../telemetry/fake_error_reporter.dart';

void main() {
  final anImage = http.Response.bytes(
    File('images/valles-marineris.webp').readAsBytesSync(),
    HttpStatus.ok,
  );
  const windows = {
    'between the paragraphs': narrowWindow,
    'beside the greeting': wideWindow,
  };
  for (final MapEntry(key: place, value: window) in windows.entries) {
    testWidgets('with the portrait $place, the section keeps its size when '
        "the portrait's images load", (tester) async {
      final response = Completer<http.Response>();
      await tester.pumpAbout(window: window, answer: (_) => response.future);
      final sizeBefore = tester.getSize(find.byType(AboutSection));
      final images = find.descendant(
        of: find.byType(Portrait),
        matching: find.byType(RawImage),
      );
      expect(images, findsNothing);

      response.complete(anImage);
      await tester.waitForPortrait();

      expect(images, findsNWidgets(2));
      expect(tester.getSize(find.byType(AboutSection)), sizeBefore);
    });

    for (final (problem, path, badResponse) in [
      (
        'a missing photo',
        portraitPhotoPath,
        http.Response('', HttpStatus.notFound),
      ),
      (
        'a missing sky',
        portraitSkyPath,
        http.Response('', HttpStatus.notFound),
      ),
      (
        'a photo that is not an image',
        portraitPhotoPath,
        http.Response('<!DOCTYPE html>', HttpStatus.ok),
      ),
    ]) {
      testWidgets('with the portrait $place, $problem is reported once, and '
          'hides the portrait', (tester) async {
        final errorReporter = FakeErrorReporter();
        await tester.pumpAbout(
          window: window,
          answer: (requestedPath) async =>
              requestedPath == '/$path' ? badResponse : anImage,
          errorReporter: errorReporter,
        );
        await tester.waitForPortrait();
        // Wait longer than Riverpod does before it runs a failed provider
        // again.
        await tester.pump(const Duration(minutes: 1));

        expect(errorReporter.errors, hasLength(1));
        expect(find.byType(Portrait), findsNothing);
      });
    }
  }
}

extension on WidgetTester {
  /// Shows the section. [answer] responds to a request for a path.
  Future<void> pumpAbout({
    required Size window,
    required Future<http.Response> Function(String path) answer,
    ErrorReporter errorReporter = const ErrorReporter(),
  }) {
    addTearDown(view.reset);
    view.devicePixelRatio = 1;
    view.physicalSize = window;
    return http.runWithClient(
      () => pumpWidget(
        ProviderScope(
          overrides: [errorReporterProvider.overrideWithValue(errorReporter)],
          child: MaterialApp(
            theme: siteTheme(.large),
            home: const SingleChildScrollView(child: AboutSection()),
          ),
        ),
      ),
      () => MockClient((request) => answer(request.url.path)),
    );
  }

  /// Waits until the portrait's images load or fail to.
  Future<void> waitForPortrait() async {
    while (container().read(portraitImagesProvider).isLoading) {
      // Give the engine real time to decode the images, because the test's
      // clock is fake.
      await runAsync(() => Future<void>.delayed(Durations.short1));
      await pump();
    }
  }
}
