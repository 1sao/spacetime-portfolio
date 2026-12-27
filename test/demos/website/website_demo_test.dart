import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/browser/firefox.dart';
import 'package:spacetime_portfolio/browser/web_kit.dart';
import 'package:spacetime_portfolio/demos/website/site_copier.dart';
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
  for (final (failureTime, copier) in <(String, SiteCopier)>[
    ('later', ({required maxSide}) async => throw StateError('No canvas')),
    ('at once', ({required maxSide}) => throw StateError('No canvas')),
  ]) {
    testWidgets(
      'a copy that fails $failureTime removes the demo, and sends one '
      'report',
      (tester) async {
        final reporter = FakeErrorReporter();
        await _pumpSection(tester, copier: copier, reporter: reporter);
        expect(find.text(const WebsiteDemo().note), findsOneWidget);

        await tester.pumpAndSettle();

        expect(find.text('This website'), findsOneWidget);
        expect(find.text(const WebsiteDemo().note), findsNothing);
        expect(reporter.errors, hasLength(1));
      },
    );
  }

  testWidgets('the demo repeats its copies only while it is in view', (
    tester,
  ) async {
    final copier = await _CountingCopier.create(tester);
    await _pumpSection(tester, copier: copier.copy);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(copier.copies, 1, reason: 'the copy before the demo is in view');

    await _showDemo(tester);
    copier.copies = 0;
    await _pumpHalfSeconds(tester, 2);
    expect(copier.copies, 2);

    _scrollPosition(tester).jumpTo(0);
    await tester.pumpAndSettle();
    copier.copies = 0;
    await _pumpHalfSeconds(tester, 6);
    expect(copier.copies, 0);
  });

  testWidgets('a larger window of the same shape brings the demo into view', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 625);
    addTearDown(tester.view.reset);
    final copier = await _CountingCopier.create(tester);
    await _pumpSection(tester, copier: copier.copy, spaceAbove: 1000);
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(2000, 1250);
    await tester.pumpAndSettle();
    copier.copies = 0;
    await _pumpHalfSeconds(tester, 2);

    expect(copier.copies, 2);
  });

  for (final (name, platform, isFirefox, isWebKit, matcher)
      in <(String, TargetPlatform, bool, bool, Matcher)>[
        ('Android', .android, false, false, isZero),
        ('iOS', .iOS, false, true, isZero),
        ('Firefox on a computer', .macOS, true, false, isZero),
        ('Safari on a computer', .macOS, false, true, isZero),
        ('another browser on a computer', .macOS, false, false, greaterThan(5)),
      ]) {
    testWidgets('copies during a scroll: $name', (tester) async {
      final copier = await _CountingCopier.create(tester);
      await _pumpSection(
        tester,
        copier: copier.copy,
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
      copier.copies = 0;
      await _pumpFrames(tester, const Duration(seconds: 1));

      expect(copier.copies, matcher);
      await tester.pumpAndSettle();
    }, variant: TargetPlatformVariant.only(platform));
  }

  testWidgets('with reduced motion, the demo copies again only after a scroll '
      'or a new window size', (tester) async {
    addTearDown(tester.view.reset);
    final copier = await _CountingCopier.create(tester);
    await _pumpSection(tester, copier: copier.copy, isMotionReduced: true);
    await _showDemo(tester);
    copier.copies = 0;
    await _pumpHalfSeconds(tester, 6);
    expect(copier.copies, 0);

    final position = _scrollPosition(tester);
    position.jumpTo(position.pixels - 20);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(copier.copies, 1);

    copier.copies = 0;
    tester.view.physicalSize = tester.view.physicalSize * 0.95;
    await tester.pumpAndSettle();
    expect(copier.copies, 1);
  });

  for (final (isMotionReduced, name) in [
    (false, 'the first copy after a scroll fades in over the old one'),
    (true, 'with reduced motion, no copy fades in'),
  ]) {
    testWidgets(name, (tester) async {
      final copier = await _CountingCopier.create(tester);
      await _pumpSection(
        tester,
        copier: copier.copy,
        isMotionReduced: isMotionReduced,
      );
      await _showDemo(tester);
      final position = _scrollPosition(tester);
      position.jumpTo(position.pixels - 20);
      await _pumpFrames(tester, const Duration(milliseconds: 300));

      expect(copier.liveCopies, isMotionReduced ? 1 : 2);

      await _pumpFrames(tester, const Duration(milliseconds: 160));
      expect(copier.liveCopies, 1);

      await tester.pumpWidget(const SizedBox());
      expect(copier.liveCopies, 0);
    });
  }

  testWidgets('a copy that ends after the demo is gone is disposed', (
    tester,
  ) async {
    final image = (await tester.runAsync(
      () => createTestImage(width: 8, height: 5),
    ))!;
    final copy = Completer<ui.Image>();
    await _pumpSection(tester, copier: ({required maxSide}) => copy.future);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());

    copy.complete(image);
    await tester.pumpAndSettle();

    expect(image.debugDisposed, isTrue);
  });
}

class _CountingCopier {
  _CountingCopier._(this._image);

  static Future<_CountingCopier> create(WidgetTester tester) async {
    final image = (await tester.runAsync(
      () => createTestImage(width: 8, height: 5),
    ))!;
    addTearDown(image.dispose);
    return _CountingCopier._(image);
  }

  final ui.Image _image;
  final _clones = <ui.Image>[];
  int copies = 0;

  int get liveCopies => _clones.where((clone) => !clone.debugDisposed).length;

  Future<ui.Image> copy({required int maxSide}) async {
    copies++;
    final clone = _image.clone();
    _clones.add(clone);
    return clone;
  }
}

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
  required SiteCopier copier,
  FakeErrorReporter? reporter,
  double spaceAbove = 3000,
  bool isMotionReduced = false,
  bool isFirefox = false,
  bool isWebKit = false,
}) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      siteCopierProvider.overrideWithValue(copier),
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
