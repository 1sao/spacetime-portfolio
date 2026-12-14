import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:spacetime_portfolio/scene/shots/cursor_position.dart';
import 'package:spacetime_portfolio/ui/reading/app_demo/device_frame.dart';
import 'package:spacetime_portfolio/ui/reading/app_demo/device_lean.dart';
import 'package:spacetime_portfolio/viewport/lifecycle_resumed.dart';
import 'package:spacetime_portfolio/viewport/motion.dart';
import 'package:vector_math/vector_math_64.dart' show Vector2;

import '../../../pump_app.dart';

void main() {
  test('a device that leans toward the top left turns its screen there', () {
    final transform = DevicePose.front.transform(
      scale: 1,
      lean: (turn: 0.03, tilt: -0.03),
    );
    Offset corner(double x, double y) =>
        MatrixUtils.transformPoint(transform, Offset(x, y));
    final (topLeft, topRight) = (corner(-100, -200), corner(100, -200));
    final (bottomLeft, bottomRight) = (corner(-100, 200), corner(100, 200));

    // The far edges look shorter.
    expect(
      (topLeft - bottomLeft).distance,
      lessThan((topRight - bottomRight).distance),
    );
    expect(
      (topLeft - topRight).distance,
      lessThan((bottomLeft - bottomRight).distance),
    );
  });

  testWidgets('a device leans toward the cursor on both axes', (tester) async {
    final lean = await _pumpLean(tester);

    await _moveCursorAndWait(tester, to: Vector2(0, 0));

    expect(lean.value.turn, greaterThan(0));
    expect(lean.value.tilt, lessThan(0));
  });

  testWidgets('a device holds its lean while the cursor is over it', (
    tester,
  ) async {
    final lean = await _pumpLean(tester);
    await _moveCursorAndWait(
      tester,
      to: Vector2(0, 0),
      wait: const Duration(milliseconds: 200),
    );
    final leanOnEntry = lean.value;

    await _moveCursorAndWait(tester, to: Vector2(0.5, 0.5));

    expect(leanOnEntry, isNot(noLean));
    expect(lean.value, leanOnEntry);
  });

  testWidgets('a device goes back to no lean when the cursor leaves', (
    tester,
  ) async {
    final lean = await _pumpLean(tester);
    await _moveCursorAndWait(tester, to: Vector2(0, 0));

    await _moveCursorAndWait(tester, to: null);

    expect(lean.value, noLean);
  });

  testWidgets('with reduced motion, a device does not lean', (tester) async {
    final lean = await _pumpLean(tester, isMotionReduced: true);

    await _moveCursorAndWait(tester, to: Vector2(0, 0));

    expect(lean.value, noLean);
  });

  testWidgets('a device on the page leans when the mouse moves', (
    tester,
  ) async {
    await pumpApp(tester, isLifecycleResumed: true);
    final device = find.byType(DeviceFrame).first;
    await tester.ensureVisible(device);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: .zero);

    await mouse.moveTo(const Offset(5, 5));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(tester.widget<DeviceFrame>(device).lean, isNot(noLean));
  });
}

const _window = Size(800, 600);

/// The lean of a 100 px square device in the middle of the window.
Future<ValueListenable<DeviceLean>> _pumpLean(
  WidgetTester tester, {
  bool isMotionReduced = false,
}) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = _window;
  late ValueListenable<DeviceLean> lean;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        isLifecycleResumedProvider.overrideWithBuild((_, _) => true),
        isMotionReducedProvider.overrideWithBuild((_, _) => isMotionReduced),
      ],
      child: MediaQuery(
        data: const MediaQueryData(size: _window),
        child: _LeanHost(onLean: (value) => lean = value),
      ),
    ),
  );
  return lean;
}

/// Moves the cursor to [to], a fraction of the window's size, or off the
/// window, and runs the scene's clock for [wait].
Future<void> _moveCursorAndWait(
  WidgetTester tester, {
  required Vector2? to,
  Duration wait = const Duration(seconds: 10),
}) async {
  ProviderScope.containerOf(tester.element(find.byType(_LeanHost)))
          .read(cursorPositionProvider)
          .value =
      to;
  await tester.pump(wait);
}

class _LeanHost extends HookConsumerWidget {
  const _LeanHost({required this.onLean});

  final ValueChanged<ValueListenable<DeviceLean>> onLean;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceKey = useMemoized(GlobalKey.new);
    onLean(useDeviceLean(ref, deviceKey: deviceKey));
    return Center(child: SizedBox.square(key: deviceKey, dimension: 100));
  }
}
