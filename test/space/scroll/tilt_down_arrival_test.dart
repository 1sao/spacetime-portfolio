import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/space/scroll/tilt_down_arrival.dart';

import '../../matchers.dart';
import 'scripts.dart';

void main() {
  test('in a crossfade, the tilt turns the view that fades out too', () {
    final stations = wideWindowScript().stations;
    final outgoing = wideWindowScript().shotAt(stations[1].middleOffset);
    final shot = wideWindowScript()
        .shotAt(stations[2].middleOffset)
        .copyWith(outgoingShot: (shot: outgoing, opacity: 0.8));
    final tilt = TiltDownArrival(move: ValueNotifier(500));

    final tilted = tilt.shotAt(shot, remaining: 0.5).outgoingShot!;

    final alone = tilt.shotAt(outgoing, remaining: 0.5);
    expect(tilted.opacity, 0.8);
    expect(alone.camera.forward.angleTo(outgoing.camera.forward), isNot(0));
    expect(
      tilted.shot.camera.forward.distanceTo(alone.camera.forward),
      nearlyEquals(0),
    );
  });
}
