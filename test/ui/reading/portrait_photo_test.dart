import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/telemetry/error_reporter.dart';
import 'package:spacetime_portfolio/ui/reading/portrait.dart';
import 'package:spacetime_portfolio/ui/reading/portrait_photo.dart';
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
    'beside the text': wideWindow,
  };
  for (final MapEntry(key: place, value: window) in windows.entries) {
    testWidgets('with the portrait $place, the section keeps its size when '
        'the photo loads', (tester) async {
      final response = Completer<http.Response>();
      await tester.pumpAbout(window: window, answer: (_) => response.future);
      final sizeBefore = tester.getSize(find.byType(AboutSection));
      expect(tester.photo, isNull);

      response.complete(anImage);
      await tester.waitForPhoto();

      expect(tester.photo, isNotNull);
      expect(tester.getSize(find.byType(AboutSection)), sizeBefore);
    });

    for (final (problem, badResponse) in [
      ('a missing photo', http.Response('', HttpStatus.notFound)),
      (
        'a photo that is not an image',
        http.Response('<!DOCTYPE html>', HttpStatus.ok),
      ),
    ]) {
      testWidgets('with the portrait $place, $problem is reported once, and '
          'hides the portrait', (tester) async {
        final errorReporter = FakeErrorReporter();
        await tester.pumpAbout(
          window: window,
          answer: (_) async => badResponse,
          errorReporter: errorReporter,
        );
        await tester.waitForPhoto();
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

  /// Waits until the photo loads or fails to.
  Future<void> waitForPhoto() async {
    while (container().read(portraitPhotoProvider).isLoading) {
      // Give the engine real time to decode the photo, because the test's
      // clock is fake.
      await runAsync(() => Future<void>.delayed(Durations.short1));
      await pump();
    }
  }

  ui.Image? get photo => widget<RawImage>(
    find.descendant(of: find.byType(Portrait), matching: find.byType(RawImage)),
  ).image;
}
