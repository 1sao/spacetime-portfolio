import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/frame_loop.dart';
import 'package:spacetime_portfolio/scene/framing/scroll_script_provider.dart';
import 'package:spacetime_portfolio/scene/page_scroll.dart';
import 'package:spacetime_portfolio/scene/softness/section_softness.dart';
import 'package:spacetime_portfolio/space/scene_softness.dart';
import 'package:spacetime_portfolio/viewport/web_kit.dart';

import '../../pump_app.dart';
import '../../space/scroll/scripts.dart';

void main() {
  testWidgets('with a section softness, the scene is sharp on the Landing '
      'and soft in a section', (tester) async {
    await pumpApp(tester);
    await tester.pump();
    final container = tester.container();
    container.read(sectionSoftnessProvider).value = SceneSoftness.soft;
    SceneSoftness softness() =>
        container.read(frameSnapshotListenableProvider).value.softness;
    expect(softness(), SceneSoftness.sharp);

    final firstSection = container.read(scrollScriptProvider).stations[1];
    container
        .read(pageScrollControllerProvider)
        .jumpTo(firstSection.middleOffset);
    // Wait until the camera arrives.
    await tester.pumpAndSettle();
    expect(softness(), SceneSoftness.soft);
  });

  for (final isWebKit in [false, true]) {
    final canSoften = !isWebKit;
    testWidgets(
      '${isWebKit ? 'in' : 'outside'} WebKit, a crossfade between sections '
      '${canSoften ? 'softens the scene' : 'keeps the scene sharp'}',
      (tester) async {
        await pumpApp(
          tester,
          overrides: [isWebKitProvider.overrideWithValue(isWebKit)],
        );
        await tester.pump();
        final container = tester.container();
        final stations = container.read(scrollScriptProvider).stations;
        final scroll = container.read(pageScrollControllerProvider);
        scroll.jumpTo(stations[1].middleOffset);
        await tester.pumpAndSettle();

        final frame = container.read(frameSnapshotListenableProvider);
        final softnesses = <SceneSoftness>{};
        void addSoftness() => softnesses.add(frame.value.softness);
        frame.addListener(addSoftness);
        addTearDown(() => frame.removeListener(addSoftness));
        scroll.jumpTo(stations[2].middleOffset);
        await tester.pumpAndSettle();
        expect(softnesses.any((softness) => !softness.isSharp), canSoften);
      },
    );
  }
}
