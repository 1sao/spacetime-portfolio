import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/demos/device_kind.dart';
import 'package:spacetime_portfolio/ui/reading/app_demo/device_frame.dart';

void main() {
  testWidgets('an app keeps its scroll offset when the pose of its device '
      'changes', (tester) async {
    final list = ScrollController();
    addTearDown(list.dispose);
    Future<void> pumpDevice(DevicePose pose) => tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: Center(
          child: FittedBox(
            child: DeviceFrame(
              device: .phone,
              pose: pose,
              screenSize: DeviceKind.phone.screenSize,
              screen: ListView(
                controller: list,
                children: const [SizedBox(height: 3000)],
              ),
            ),
          ),
        ),
      ),
    );
    await pumpDevice(.turnedRight);
    list.jumpTo(100);

    await pumpDevice(.front);

    expect(list.offset, 100);
  });
}
