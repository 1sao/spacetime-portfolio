import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:spacetime_portfolio/scene/frame_loop.dart';
import 'package:spacetime_portfolio/ui/reading/playground/use_hole_position.dart';
import 'package:spacetime_portfolio/viewport/window_size.dart';

void main() {
  testWidgets('gives the hole\'s place from the corner of a widget that is in '
      'the window', (tester) async {
    const corner = Offset(100, 50);
    final hole = await tester.pumpListenerAt(corner);
    final frame = tester
        .element(find.byKey(_key))
        .container
        .read(frameSnapshotListenableProvider)
        .value;
    final holeInWindow = frame.camera.project(.zero(), frame.screen)!;

    expect(hole! + corner, Offset(holeInWindow.x, holeInWindow.y));
    expect(await tester.pumpListenerAt(const Offset(100, 700)), isNull);
  });
}

final _key = GlobalKey();

extension on BuildContext {
  ProviderContainer get container => ProviderScope.containerOf(this);
}

extension on WidgetTester {
  Future<Offset?> pumpListenerAt(Offset corner) async {
    Offset? hole;
    const window = WindowSize(width: 800, smallHeight: 600, largeHeight: 600);
    await pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [windowSizeProvider.overrideWithBuild((_, _) => window)],
        child: Directionality(
          textDirection: .ltr,
          child: Stack(
            children: [
              Positioned(
                left: corner.dx,
                top: corner.dy,
                child: HookConsumer(
                  builder: (_, ref, _) {
                    useHolePosition(
                      ref,
                      _key,
                      isEnabled: true,
                      onMove: (it) => hole = it,
                    );
                    return SizedBox.square(key: _key, dimension: 100);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await pump();
    return hole;
  }
}
