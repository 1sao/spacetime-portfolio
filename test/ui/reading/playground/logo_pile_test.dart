import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/ui/reading/playground/logo_pile.dart';
import 'package:spacetime_portfolio/ui/reading/playground/play_area.dart';
import 'package:spacetime_portfolio/ui/reading/playground/scroll_push.dart';
import 'package:spacetime_portfolio/ui/reading/playground/tech_logos.dart';
import 'package:spacetime_portfolio/ui/reading/portrait.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the logos come to rest in boxes of many sizes', () {
    for (var width = 710.0; width < 1000; width += 30) {
      for (var height = 480.0; height < 700; height += 22) {
        final box = _Box(Size(width, height));
        final pile = _pileIn(box)..skipToRest();
        expect(pile.isStill, isTrue, reason: '${box.size}');
        pile
          ..expectInside(box)
          ..dispose();
      }
    }
  });

  test(
    'no logo can be dragged into the portrait, also when the pile reaches up '
    'to it',
    () {
      for (var height = 340.0; height < 500; height += 20) {
        final box = _Box(Size(856, height));
        final pile = _pileIn(box)..skipToRest();
        for (final logo in TechLogo.values) {
          pile.grab(logo, pile.poseOf(logo)!.center);
          for (var time = 0.0; time < 1; time += 1 / 60) {
            pile
              ..moveGrab(logo, box.portrait.center)
              ..advance(1 / 60);
          }
          final distance =
              (pile.poseOf(logo)!.center - box.portrait.center).distance;
          expect(distance, greaterThan(60), reason: '$logo at height $height');
          pile.release(logo);
        }
        pile.dispose();
      }
    },
  );

  test('after the box changes its size, the logos come to rest inside it', () {
    final random = math.Random(1);
    final pile = _pileIn(const _Box(Size(856, 510)))..skipToRest();
    for (var i = 0; i < 200; i++) {
      final box = _Box(
        Size(710 + random.nextDouble() * 280, 480 + random.nextDouble() * 200),
      );
      pile
        ..fitIn(box)
        ..skipToRest();
      expect(pile.isStill, isTrue);
      pile.expectInside(box);
    }
    pile.dispose();
  });

  for (final frameSeconds in [1 / 120, 1 / 60, 1 / 20]) {
    test('at ${(1 / frameSeconds).round()} fps, logos that are thrown hard or '
        'pulled into a gap stay inside the box, and come to rest', () {
      const box = _Box(Size(856, 510));
      final random = math.Random(1);
      final pile = _pileIn(box)..skipToRest();

      void dragTo(TechLogo logo, Offset target, {required double seconds}) {
        for (var time = 0.0; time < seconds; time += frameSeconds) {
          pile
            ..moveGrab(logo, target)
            ..advance(frameSeconds)
            ..expectInside(box);
        }
      }

      for (var i = 0; i < 100; i++) {
        final logo = TechLogo.values[random.nextInt(TechLogo.values.length)];
        pile.grab(logo, pile.poseOf(logo)!.center);
        if (i.isEven) {
          // Up to far outside the box.
          final target = Offset(
            (random.nextDouble() * 7 - 3) * box.size.width,
            (random.nextDouble() * 7 - 3) * box.size.height,
          );
          dragTo(logo, target, seconds: 0.2);
        } else {
          final gapCenter = random.nextBool()
              ? _floorGapWidth / 2
              : box.size.width - _floorGapWidth / 2;
          dragTo(logo, Offset(gapCenter, box.size.height - 50), seconds: 0.7);
          dragTo(logo, Offset(gapCenter, box.size.height + 300), seconds: 0.7);
        }
        pile.release(logo);
      }
      for (var time = 0.0; time < 20 && !pile.isStill; time += frameSeconds) {
        pile
          ..advance(frameSeconds)
          ..expectInside(box);
      }
      expect(pile.isStill, isTrue);
      pile.dispose();
    });
  }

  test('after each hard throw, the logos come to rest within 10 s', () {
    const box = _Box(Size(856, 400));
    final random = math.Random(25);
    final pile = _pileIn(box)..skipToRest();
    for (var i = 0; i < 100; i++) {
      final logo = TechLogo.values[random.nextInt(TechLogo.values.length)];
      final target = Offset(
        (random.nextDouble() * 3 - 1) * box.size.width,
        (random.nextDouble() * 3 - 1) * box.size.height,
      );
      pile.grab(logo, pile.poseOf(logo)!.center);
      for (var time = 0.0; time < 0.2; time += 1 / 60) {
        pile
          ..moveGrab(logo, target)
          ..advance(1 / 60);
      }
      pile.release(logo);
      for (var time = 0.0; time < 10 && !pile.isStill; time += 1 / 60) {
        pile.advance(1 / 60);
      }
      expect(pile.isStill, isTrue, reason: 'after throw $i');
    }
    pile.dispose();
  });

  test('a logo that is held still in the air falls when it is let go', () {
    const box = _Box(Size(856, 510));
    final pile = _pileIn(box)..skipToRest();
    const inTheAir = Offset(650, 380);
    pile.grab(.git, pile.poseOf(.git)!.center);
    for (var time = 0.0; time < 10; time += 1 / 60) {
      pile
        ..moveGrab(.git, inTheAir)
        ..advance(1 / 60);
    }
    expect(pile.poseOf(.git)!.center.dy, closeTo(inTheAir.dy, 10));
    pile
      ..release(.git)
      ..skipToRest();
    expect(pile.poseOf(.git)!.center.dy, greaterThan(inTheAir.dy + 40));
    pile.dispose();
  });

  test('a logo in the air keeps falling after the tab was hidden', () {
    const box = _Box(Size(856, 510));
    final pile = _pileIn(box)..skipToRest();
    const inTheAir = Offset(650, 380);
    pile.grab(.git, pile.poseOf(.git)!.center);
    for (var time = 0.0; time < 1; time += 1 / 60) {
      pile
        ..moveGrab(.git, inTheAir)
        ..advance(1 / 60);
    }
    pile
      ..release(.git)
      ..advance(60)
      ..skipToRest();
    expect(pile.poseOf(.git)!.center.dy, greaterThan(inTheAir.dy + 40));
    pile.dispose();
  });

  test('the hole wakes the logos, and pulls one that falls near it', () {
    double fallNear({required bool hasHole}) {
      const box = _Box(Size(856, 510));
      final pile = _pileIn(box)..skipToRest();
      if (hasHole) {
        pile.updateHolePosition(const Offset(1100, 380));
        expect(pile.isStill, isFalse);
      }
      pile.grab(.git, pile.poseOf(.git)!.center);
      for (var time = 0.0; time < 1; time += 1 / 60) {
        pile
          ..moveGrab(.git, const Offset(780, 300))
          ..advance(1 / 60);
      }
      pile.release(.git);
      for (var time = 0.0; time < 0.4; time += 1 / 60) {
        pile.advance(1 / 60);
      }
      final x = pile.poseOf(.git)!.center.dx;
      pile.dispose();
      return x;
    }

    expect(fallNear(hasHole: true), greaterThan(fallNear(hasHole: false) + 1));
  });

  test('fast, jerky scrolls do not push logos out of the box', () {
    const box = _Box(Size(856, 510));
    final random = math.Random(1);
    final pile = _pileIn(box)..skipToRest();
    var scrollPush = ScrollPush(startOffset: 0);
    var offset = 0.0;
    for (var i = 0; i < 100; i++) {
      final scrollSpeed = (random.nextDouble() - 0.5) * 20000;
      for (var frame = 0; frame < 20; frame++) {
        offset += scrollSpeed / 60;
        pile
          ..push(scrollPush.next(scrollOffset: offset, seconds: 1 / 60))
          ..advance(1 / 60)
          ..expectInside(box);
      }
      if (i.isEven) scrollPush = ScrollPush(startOffset: offset);
    }
    pile.dispose();
  });

  test('a logo on the speech box stays on it when the box changes its height, '
      'and falls when it closes', () {
    const box = _Box(Size(856, 510));
    Rect speechBox({required double height}) => .fromCenter(
      center: box.portrait.centerRight,
      width: box.portrait.width,
      height: height,
    );
    final pile = _pileIn(box)..skipToRest();
    double yOfGit() => pile.poseOf(.git)!.center.dy;
    void runFor(double seconds) {
      for (var time = 0.0; time < seconds; time += 1 / 60) {
        pile.advance(1 / 60);
      }
    }

    pile
      ..speechBox = speechBox(height: 100)
      ..grab(.git, pile.poseOf(.git)!.center);
    // Around the portrait, because the box is in the way.
    for (final point in [
      box.portrait.bottomLeft + const Offset(-20, 30),
      box.portrait.topLeft + const Offset(-20, 0),
      box.portrait.topRight,
    ]) {
      pile.moveGrab(.git, point);
      runFor(1);
    }
    pile.release(.git);
    runFor(5);
    for (final height in const [140.0, 100.0]) {
      pile.speechBox = speechBox(height: height);
      runFor(5);
      expect(yOfGit(), lessThan(speechBox(height: height).top));
    }
    pile.speechBox = null;
    runFor(5);
    expect(yOfGit(), greaterThan(speechBox(height: 100).bottom));
    pile.dispose();
  });
}

const _floorGapWidth = 36.0;

LogoPile _pileIn(_Box box) => LogoPile(logoHeight: 48)..fitIn(box);

/// As in the About section: text at the left, and the portrait at the right.
class _Box {
  const _Box(this.size);

  final Size size;

  Rect get portrait => Offset(size.width - 276, 26) & const .square(240);

  List<Rect> get textLines => [
    for (var top = 30.0; top < size.height - 120; top += 29)
      .fromLTWH(36, top, size.width - 380 - 40 * math.sin(top), 29),
  ];
}

extension on LogoPile {
  void fitIn(_Box box) => fit(
    PlayArea(
      size: box.size,
      floorGapWidth: _floorGapWidth,
      textLines: box.textLines,
      obstacleParts: Portrait.convexOutlineIn(box.portrait),
      dropPoint: box.portrait.center,
    ),
  );

  void expectInside(_Box box) {
    // The center of a logo that is stuck in a gap can be under the floor.
    final centers = Rect.fromLTWH(0, 0, box.size.width, box.size.height + 24);
    for (final logo in TechLogo.values) {
      final center = poseOf(logo)?.center;
      expect(center, isNotNull, reason: '$logo dropped again');
      expect(centers.contains(center!), isTrue, reason: '$logo at $center');
      expect(
        box.textLines.any((line) => line.deflate(5).contains(center)),
        isFalse,
        reason: '$logo at $center is in the text',
      );
    }
  }
}
