import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spacetime_portfolio/ui/reading/playground/logo_pile_view.dart';
import 'package:spacetime_portfolio/ui/reading/playground/logo_pile_with_speech.dart';
import 'package:spacetime_portfolio/ui/reading/playground/speech/logo_opinions.dart';
import 'package:spacetime_portfolio/ui/reading/playground/speech/speech_box.dart';
import 'package:spacetime_portfolio/ui/reading/playground/speech/speech_box_painter.dart';
import 'package:spacetime_portfolio/ui/reading/playground/tech_logos.dart';
import 'package:spacetime_portfolio/ui/reading/portrait.dart';
import 'package:spacetime_portfolio/ui/spacing.dart';
import 'package:spacetime_portfolio/ui/theme.dart';
import 'package:spacetime_portfolio/viewport/reading_panel.dart';
import 'package:spacetime_portfolio/viewport/window_size.dart';

import '../../../site_fonts.dart';

void main() {
  setUpAll(loadSiteFonts);

  testWidgets('the speech box closes one second after the drag, but not before '
      'it shows the whole text', (tester) async {
    await tester.pumpFallenLogos();
    final drag = await tester.grab(.jetpackCompose);
    await tester.pumpFor(const Duration(seconds: 1));
    await drag.up();
    final typingTime = tester.typingTimeOf(.jetpackCompose);

    await tester.pumpFor(typingTime - const Duration(milliseconds: 100));
    expect(tester.topic, TechLogo.jetpackCompose);
    await tester.pumpFor(const Duration(milliseconds: 600));
    expect(tester.topic, isNull);

    final shortDrag = await tester.grab(.git);
    await tester.pumpFor(const Duration(seconds: 5));
    await shortDrag.up();
    await tester.pumpFor(const Duration(milliseconds: 900));
    expect(tester.topic, TechLogo.git);
    await tester.pumpFor(const Duration(milliseconds: 300));
    expect(tester.topic, isNull);
  });

  testWidgets('the eyes glow for a favorite until the speech box closes', (
    tester,
  ) async {
    await tester.pumpFallenLogos();
    final drag = await tester.grab(.kotlinMultiplatform);
    await tester.pumpFor(const Duration(seconds: 5));
    expect(tester.areEyesLit, isTrue);
    await drag.up();
    await tester.pumpFor(const Duration(milliseconds: 800));
    expect(tester.areEyesLit, isTrue);
    await tester.pumpFor(const Duration(milliseconds: 400));
    expect(tester.topic, isNull);
    expect(tester.areEyesLit, isFalse);

    await tester.grab(.flutter);
    await tester.pumpFor(const Duration(seconds: 1));
    expect(tester.topic, TechLogo.flutter);
    expect(tester.areEyesLit, isFalse);
  });

  testWidgets('a grab during the last second keeps the speech box open, with '
      'the text of the new logo', (tester) async {
    await tester.pumpFallenLogos();
    final drag = await tester.grab(.git);
    await tester.pumpFor(const Duration(seconds: 3));
    await drag.up();
    await tester.pumpFor(const Duration(milliseconds: 500));

    await tester.grab(.swift);
    await tester.pumpFor(const Duration(seconds: 2));
    expect(tester.topic, TechLogo.swift);
  });

  testWidgets('the held logo cannot go behind the speech box', (tester) async {
    await tester.pumpFallenLogos();
    final box = SpeechBox.spaceBeside(Portrait.diamondIn(_portrait))
        .shift(tester.pileBounds.topLeft);
    final drag = await tester.grab(.dart);
    await tester.pumpFor(const Duration(seconds: 1));
    await drag.moveTo(box.bottomCenter + const Offset(0, 100));
    await tester.pumpFor(const Duration(seconds: 1));
    await drag.moveTo(box.center);
    await tester.pumpFor(const Duration(seconds: 1));

    expect(
      tester.getCenter(_image(.dart)).dy,
      greaterThan(tester.getRect(_frame).bottom),
    );
  });

  testWidgets(
    'while the held logo is stuck where the speech box opens, the box '
    'stays closed',
    (tester) async {
      await tester.pumpFallenLogos();
      final diamond = Portrait.diamondIn(_portrait)
          .shift(tester.pileBounds.topLeft);
      var drag = await tester.grab(.android);
      // Around the photo, because the open box is in the way.
      for (final point in [
        diamond.bottomLeft + const Offset(-60, 60),
        diamond.topLeft + const Offset(-60, -80),
        diamond.topRight + const Offset(0, -80),
      ]) {
        await drag.moveTo(point);
        await tester.pumpFor(const Duration(seconds: 1));
      }
      await drag.up();
      await tester.pumpFor(const Duration(seconds: 10));
      final stuck = tester.getCenter(_image(.android));
      expect(stuck.dy, closeTo(diamond.center.dy, 60));

      drag = await tester.grab(.android);
      await tester.pumpFor(const Duration(seconds: 1));
      expect(tester.topic, isNull);
      expect(
        (tester.getCenter(_image(.android)) - stuck).distance,
        lessThan(5),
      );

      await drag.moveTo(diamond.topRight + const Offset(0, -60));
      await tester.pumpFor(const Duration(seconds: 1));
      expect(tester.topic, TechLogo.android);
    },
  );

  for (final width in const [1200.0, 1440.0, 1920.0]) {
    for (final textScale in const [1.0, 2.0]) {
      testWidgets('at $width px and a text scale of $textScale, each text fits '
          'beside the diamond', (tester) async {
        tester.view
          ..physicalSize = Size(width, 900)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        // Where About shows the portrait.
        final panel = ReadingPanel.of(width);
        final textWidth = panel.width - 2 * SiteSpacing.readerPad;
        final portraitSize = math.min(
          260.0,
          (textWidth - SiteSpacing.columnGap) / 3,
        );
        final portraitRight = panel.right - SiteSpacing.readerPad;
        final diamond = Portrait.diamondIn(
          Offset(portraitRight - portraitSize, 30) & .square(portraitSize),
        );
        for (final logo in TechLogo.values) {
          Rect? box;
          await tester.pumpWidget(
            MediaQuery.withClampedTextScaling(
              minScaleFactor: textScale,
              child: MaterialApp(
                theme: siteTheme(WidthClass.large),
                home: Stack(
                  children: [
                    SpeechBox(
                      diamond: diamond,
                      text: logo.opinion,
                      onShapeChange: (shape) => box = shape,
                      onTyped: () {},
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(box!.top, greaterThanOrEqualTo(diamond.top));
          expect(box!.bottom, lessThanOrEqualTo(diamond.bottom));
          expect(box!.right, lessThan(width));
          if (textScale == 1) {
            final text = find.textContaining(logo.opinion.substring(0, 5));
            expect(
              tester.getRect(text).height,
              moreOrLessEquals(tester.getSize(text).height),
              reason: 'the text of $logo shrinks',
            );
          }
        }
      });
    }
  }
}

const _size = Size(856, 600);
const _portrait = Rect.fromLTWH(590, 130, 248, 248);

final _box = find.byType(SpeechBox);

final _frame = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is SpeechBoxPainter,
);

Finder _image(TechLogo logo) => find.byWidgetPredicate(
  (widget) => widget is TechLogoImage && widget.logo == logo,
);

extension on WidgetTester {
  Future<void> pumpFallenLogos() async {
    view
      ..physicalSize = const Size(1440, 900)
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    final textKey = GlobalKey();
    await pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: siteTheme(WidthClass.large),
          home: SingleChildScrollView(
            child: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: _size.width,
                height: _size.height + LogoPileView.heightBelowFloor,
                child: Stack(
                  clipBehavior: .none,
                  children: [
                    SizedBox(key: textKey),
                    LogoPileWithSpeech(
                      size: Size(
                        _size.width,
                        _size.height + LogoPileView.heightBelowFloor,
                      ),
                      floorGapWidth: 36,
                      portrait: _portrait,
                      textKey: textKey,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await pumpFor(const Duration(seconds: 20));
  }

  Future<TestGesture> grab(TechLogo logo) =>
      startGesture(getCenter(_image(logo)));

  Rect get pileBounds => getRect(find.byType(LogoPileWithSpeech));

  TechLogo? get topic {
    final text = widget<SpeechBox>(_box).text;
    return TechLogo.values.where((logo) => logo.opinion == text).firstOrNull;
  }

  bool get areEyesLit => widget<Portrait>(find.byType(Portrait)).areEyesLit;

  Duration typingTimeOf(TechLogo logo) =>
      const Duration(milliseconds: 18) * logo.opinion.length;

  Future<void> pumpFor(Duration duration) async {
    const tick = Duration(milliseconds: 16);
    for (var time = Duration.zero; time < duration; time += tick) {
      await pump(tick);
    }
  }
}
