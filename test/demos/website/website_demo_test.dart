import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/browser/firefox.dart';
import 'package:spacetime_portfolio/browser/web_kit.dart';
import 'package:spacetime_portfolio/demos/website/site_screenshot_taker.dart';
import 'package:spacetime_portfolio/demos/website/website_demo.dart';
import 'package:spacetime_portfolio/demos/website/website_screen.dart';
import 'package:spacetime_portfolio/scene/page_scroll.dart';
import 'package:spacetime_portfolio/telemetry/error_reporter.dart';
import 'package:spacetime_portfolio/ui/sections/personal_section.dart';
import 'package:spacetime_portfolio/ui/theme.dart';
import 'package:spacetime_portfolio/viewport/lifecycle_resumed.dart';
import 'package:spacetime_portfolio/viewport/motion.dart';

import '../../telemetry/fake_error_reporter.dart';

void main() {
  testWidgets('a screenshot that fails removes the demo, and sends one '
      'report', (tester) async {
    final reporter = FakeErrorReporter();
    await _pumpSection(
      tester,
      screenshotTaker: ({required maxSide}) async =>
          throw StateError('No canvas'),
      reporter: reporter,
    );
    expect(find.text(const WebsiteDemo().note), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('This website'), findsOneWidget);
    expect(find.text(const WebsiteDemo().note), findsNothing);
    expect(reporter.errors, hasLength(1));
  });

  testWidgets('the demo repeats its screenshots only while it is in view', (
    tester,
  ) async {
    final screenshotTaker = await _CountingScreenshotTaker.create(tester);
    await _pumpSection(tester, screenshotTaker: screenshotTaker.take);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(
      screenshotTaker.count,
      1,
      reason: 'the screenshot before the demo is in view',
    );

    await _showDemo(tester);
    screenshotTaker.count = 0;
    await _pumpHalfSeconds(tester, 2);
    expect(screenshotTaker.count, 2);

    _scrollPosition(tester).jumpTo(0);
    await tester.pumpAndSettle();
    screenshotTaker.count = 0;
    await _pumpHalfSeconds(tester, 6);
    expect(screenshotTaker.count, 0);
  });

  testWidgets('a larger window of the same shape brings the demo into view', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 625);
    addTearDown(tester.view.reset);
    final screenshotTaker = await _CountingScreenshotTaker.create(tester);
    await _pumpSection(
      tester,
      screenshotTaker: screenshotTaker.take,
      spaceAbove: 1000,
    );
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(2000, 1250);
    await tester.pumpAndSettle();
    screenshotTaker.count = 0;
    await _pumpHalfSeconds(tester, 2);

    expect(screenshotTaker.count, 2);
  });

  for (final (name, platform, isFirefox, isWebKit, matcher)
      in <(String, TargetPlatform, bool, bool, Matcher)>[
        ('Android', .android, false, false, isZero),
        ('iOS', .iOS, false, true, isZero),
        ('Firefox on a computer', .macOS, true, false, isZero),
        ('Safari on a computer', .macOS, false, true, isZero),
        ('another browser on a computer', .macOS, false, false, greaterThan(5)),
      ]) {
    testWidgets('screenshots during a scroll: $name', (tester) async {
      final screenshotTaker = await _CountingScreenshotTaker.create(tester);
      await _pumpSection(
        tester,
        screenshotTaker: screenshotTaker.take,
        isFirefox: isFirefox,
        isWebKit: isWebKit,
      );
      await _showDemo(tester);
      final position = _scrollPosition(tester);
      unawaited(
        position.animateTo(
          position.pixels - 100,
          duration: const Duration(seconds: 2),
          curve: Curves.linear,
        ),
      );
      await _pumpFrames(tester, const Duration(milliseconds: 500));
      screenshotTaker.count = 0;
      await _pumpFrames(tester, const Duration(seconds: 1));

      expect(screenshotTaker.count, matcher);
      await tester.pumpAndSettle();
    }, variant: TargetPlatformVariant.only(platform));
  }

  testWidgets(
    'with reduced motion, the demo takes a screenshot only after a scroll '
    'or a new window size',
    (tester) async {
      addTearDown(tester.view.reset);
      final screenshotTaker = await _CountingScreenshotTaker.create(tester);
      await _pumpSection(
        tester,
        screenshotTaker: screenshotTaker.take,
        isMotionReduced: true,
      );
      await _showDemo(tester);
      screenshotTaker.count = 0;
      await _pumpHalfSeconds(tester, 6);
      expect(screenshotTaker.count, 0);

      final position = _scrollPosition(tester);
      position.jumpTo(position.pixels - 20);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(screenshotTaker.count, 1);

      screenshotTaker.count = 0;
      tester.view.physicalSize = tester.view.physicalSize * 0.95;
      await tester.pumpAndSettle();
      expect(screenshotTaker.count, 1);
    },
  );

  for (final (isMotionReduced, name) in [
    (false, 'each screenshot fades in over the old one'),
    (true, 'with reduced motion, no screenshot fades in'),
  ]) {
    testWidgets(name, (tester) async {
      final screenshotTaker = await _CountingScreenshotTaker.create(tester);
      await _pumpSection(
        tester,
        screenshotTaker: screenshotTaker.take,
        isMotionReduced: isMotionReduced,
      );
      await _showDemo(tester);
      final position = _scrollPosition(tester);
      position.jumpTo(position.pixels - 20);
      await _pumpFrames(tester, const Duration(milliseconds: 300));

      expect(_shownScreenshots(tester), isMotionReduced ? 1 : 2);

      await _pumpFrames(tester, const Duration(milliseconds: 160));
      expect(_shownScreenshots(tester), 1);

      await _pumpFrames(tester, const Duration(milliseconds: 300));
      expect(_shownScreenshots(tester), isMotionReduced ? 1 : 2);

      await tester.pumpWidget(const SizedBox());
      expect(screenshotTaker.hasOpenScreenshots, isFalse);
    });
  }

  testWidgets('a screenshot that ends after the demo is gone is disposed', (
    tester,
  ) async {
    final image = (await tester.runAsync(
      () => createTestImage(width: 8, height: 5, cache: false),
    ))!;
    final screenshot = Completer<ui.Image>();
    await _pumpSection(
      tester,
      screenshotTaker: ({required maxSide}) => screenshot.future,
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());

    screenshot.complete(image);
    await tester.pumpAndSettle();

    expect(image.debugDisposed, isTrue);
  });
}

class _CountingScreenshotTaker {
  _CountingScreenshotTaker._(this._image);

  static Future<_CountingScreenshotTaker> create(WidgetTester tester) async {
    final image = (await tester.runAsync(
      () => createTestImage(width: 8, height: 5, cache: false),
    ))!;
    addTearDown(image.dispose);
    return _CountingScreenshotTaker._(image);
  }

  final ui.Image _image;
  int count = 0;

  bool get hasOpenScreenshots =>
      _image.debugGetOpenHandleStackTraces()!.length > 1;

  Future<ui.Image> take({required int maxSide}) async {
    count++;
    return _image.clone();
  }
}

int _shownScreenshots(WidgetTester tester) => tester
    .widgetList<RawImage>(
      find.descendant(
        of: find.byType(WebsiteScreen),
        matching: find.byType(RawImage),
      ),
    )
    .where((it) => it.image != null)
    .length;

ScrollPosition _scrollPosition(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

/// Scrolls to the demo, and waits until the page is still.
Future<void> _showDemo(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byType(WebsiteScreen));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _pumpHalfSeconds(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _pumpFrames(WidgetTester tester, Duration duration) async {
  const frame = Duration(milliseconds: 20);
  for (var time = Duration.zero; time < duration; time += frame) {
    await tester.pump(frame);
  }
}

/// Shows the section below a space that is taller than the window.
Future<void> _pumpSection(
  WidgetTester tester, {
  required SiteScreenshotTaker screenshotTaker,
  FakeErrorReporter? reporter,
  double spaceAbove = 3000,
  bool isMotionReduced = false,
  bool isFirefox = false,
  bool isWebKit = false,
}) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      siteScreenshotTakerProvider.overrideWithValue(screenshotTaker),
      errorReporterProvider.overrideWithValue(reporter ?? FakeErrorReporter()),
      isFirefoxProvider.overrideWithValue(isFirefox),
      isWebKitProvider.overrideWithValue(isWebKit),
      isMotionReducedProvider.overrideWithBuild((_, _) => isMotionReduced),
      isLifecycleResumedProvider.overrideWithBuild((_, _) => true),
    ],
    child: MaterialApp(
      theme: siteTheme(.medium),
      home: Consumer(
        builder: (context, ref, _) => SingleChildScrollView(
          controller: ref.watch(pageScrollControllerProvider),
          child: Column(
            children: [
              SizedBox(height: spaceAbove),
              const PersonalSection(),
            ],
          ),
        ),
      ),
    ),
  ),
);
