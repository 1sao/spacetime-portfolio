import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/frame_loop.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/camera/direction_and_distance.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/frame_snapshot.dart';
import 'package:spacetime_portfolio/ui/colors.dart';
import 'package:spacetime_portfolio/ui/disk_light.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  testWidgets('where the light is brightest, body text keeps a contrast above '
      '10:1, and the lowest text tone above 4.5:1', (tester) async {
    final pixels = await _paintLight(tester, _frameWithHoleAt(0.5));

    final brightest = [
      for (var y = 0; y < _screen.height; y += 4)
        for (var x = 0; x < _screen.width; x += 4) pixels.colorAt(x, y),
    ].reduce((a, b) => a.computeLuminance() > b.computeLuminance() ? a : b);

    expect(brightest, isNot(SiteColors.enamel));
    expect(SiteColors.readingCream.contrastWith(brightest), greaterThan(10));
    expect(SiteColors.fadedPrint.contrastWith(brightest), greaterThan(4.5));
  });

  testWidgets('the light is brightest at the hole when its surface is away '
      "from the window's corner", (tester) async {
    final pixels = await _paintLight(
      tester,
      _frameWithHoleAt(0.5),
      surfaceInset: const .only(left: 120, top: 40),
    );

    final y = _screen.height ~/ 2;
    final luminances = {
      for (var x = 120; x < _screen.width; x += 4)
        x: pixels.colorAt(x, y).computeLuminance(),
    };
    final atHole = luminances[_screen.width ~/ 2]!;

    expect(luminances.values, everyElement(lessThanOrEqualTo(atHole)));
    expect(luminances[120], lessThan(atHole));
  });

  testWidgets('during a crossfade, the light is brighter at the hole of the '
      'frame that shows more', (tester) async {
    final current = _frameWithHoleAt(0.75);
    final outgoing = _frameWithHoleAt(0.25);
    Future<(double, double)> luminancesAtHolesWith(double opacity) async {
      final pixels = await _paintLight(
        tester,
        current.withOutgoing(outgoing, opacity: opacity),
      );
      final y = _screen.height ~/ 2;
      return (
        pixels.colorAt(_screen.width ~/ 4, y).computeLuminance(),
        pixels.colorAt(3 * _screen.width ~/ 4, y).computeLuminance(),
      );
    }

    final (atOutgoingEarly, atCurrentEarly) = await luminancesAtHolesWith(0.9);
    final (atOutgoingLate, atCurrentLate) = await luminancesAtHolesWith(0.1);

    expect(atOutgoingEarly, greaterThan(atCurrentEarly));
    expect(atCurrentLate, greaterThan(atOutgoingLate));
  });
}

const _screen = Screen(width: 400, height: 200);

/// A frame whose hole is at [x], a fraction of the screen's width, at half
/// of the screen's height.
FrameSnapshot _frameWithHoleAt(double x) => FrameSnapshot(
  elapsedSeconds: 0,
  clocks: const Clocks(scrollTime: 0),
  screen: _screen,
  camera: Camera(
    target: .zero(),
    fromTarget: const DirectionAndDistance(
      azimuth: 0,
      elevation: 0,
      distance: 30,
    ),
    focalLength: 400,
    screenPoint: Vector2(x, 0.5),
  ),
  bodies: const [],
);

/// The light over enamel that fills the screen inside [surfaceInset], as the
/// screen's RGBA bytes.
Future<ByteData> _paintLight(
  WidgetTester tester,
  FrameSnapshot frame, {
  EdgeInsets surfaceInset = .zero,
}) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(_screen.width, _screen.height);
  final boundary = GlobalKey();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        frameSnapshotListenableProvider.overrideWithValue(ValueNotifier(frame)),
      ],
      child: RepaintBoundary(
        key: boundary,
        child: Padding(
          padding: surfaceInset,
          child: const ColoredBox(
            color: SiteColors.enamel,
            child: DiskLight(borderRadius: .zero),
          ),
        ),
      ),
    ),
  );
  return (await tester.runAsync(() async {
    final image =
        await (boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage();
    final pixels = await image.toByteData();
    image.dispose();
    return pixels!;
  }))!;
}

extension on FrameSnapshot {
  FrameSnapshot withOutgoing(
    FrameSnapshot outgoing, {
    required double opacity,
  }) => FrameSnapshot(
    elapsedSeconds: elapsedSeconds,
    clocks: clocks,
    screen: screen,
    camera: camera,
    bodies: bodies,
    outgoingFrame: (frame: outgoing, opacity: opacity),
  );
}

extension on ByteData {
  Color colorAt(int x, int y) {
    final index = 4 * (y * _screen.width.toInt() + x);
    return Color.fromARGB(
      255,
      getUint8(index),
      getUint8(index + 1),
      getUint8(index + 2),
    );
  }
}

extension on Color {
  double contrastWith(Color other) {
    final (lighter, darker) = (computeLuminance(), other.computeLuminance());
    return (lighter + 0.05) / (darker + 0.05);
  }
}
