import 'package:flutter_test/flutter_test.dart';
import 'package:spacetime_portfolio/scene/pixel_art/held_body_views.dart';
import 'package:spacetime_portfolio/space/camera/camera.dart';
import 'package:spacetime_portfolio/space/camera/camera_turn.dart';
import 'package:spacetime_portfolio/space/camera/direction_and_distance.dart';
import 'package:spacetime_portfolio/space/clocks.dart';
import 'package:spacetime_portfolio/space/frame_snapshot.dart';
import 'package:spacetime_portfolio/space/system/body.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  final camera = Camera(
    target: Vector3.zero(),
    fromTarget: const DirectionAndDistance(
      azimuth: 0,
      elevation: 0.1,
      distance: 36,
    ),
    focalLength: 1000,
  );

  FrameSnapshot frame({
    required Vector3 bodyCenter,
    double azimuth = 0,
    double spinAngle = 0,
  }) => FrameSnapshot(
    elapsedSeconds: 0,
    clocks: const Clocks(scrollTime: 0),
    screen: const Screen(width: 1000, height: 1000),
    camera: camera.turnedAboutTarget(
      CameraTurn(azimuth: azimuth, elevation: 0),
    ),
    config: FrameConfig(skyFocalLength: camera.focalLength),
    bodies: [
      BodyPose(
        sphere: Sphere.centerRadius(bodyCenter, 1),
        reach: 1,
        spinAxis: Vector3(0, 1, 0),
        spinAngle: spinAngle,
      ),
    ],
  );

  /// Beside the hole, where the hole does not bend the rays to it.
  final beside = Vector3(14, 0, 0);

  /// Farther than the hole from a camera at azimuth 0, and a little to the
  /// right of it on the screen.
  final behind = camera.position.normalized() * -14 + Vector3(5, 0, 0);

  /// Behind the hole, a little above it on the screen.
  final nearHole = camera.position.normalized() * -14 + Vector3(0, 0.3, 0);

  test('a body keeps its view until it has turned by about an art pixel', () {
    final views = HeldBodyViews();
    final first = frame(bodyCenter: beside);

    BodyView viewOf(FrameSnapshot frame) =>
        views.viewOf(0, frame, scale: 1 / 5);

    expect(viewOf(first).frame, same(first));
    // The body's radius is about 6 art pixels.
    final littleTurned = frame(
      bodyCenter: beside,
      azimuth: 0.04,
      spinAngle: 0.04,
    );
    expect(viewOf(littleTurned).frame, same(first));
    final turned = frame(bodyCenter: beside, spinAngle: 0.5);
    expect(viewOf(turned).frame, same(turned));
  });

  test('a body behind the hole gets a new view as soon as the hole moves in '
      'front of it', () {
    final views = HeldBodyViews();
    views.viewOf(0, frame(bodyCenter: behind), scale: 1 / 5);

    final moved = frame(bodyCenter: behind, azimuth: 0.04);

    expect(views.viewOf(0, moved, scale: 1 / 5).frame, same(moved));
  });

  test('a body near the hole keeps its view only while its bent image moves '
      'less than an art pixel', () {
    final views = HeldBodyViews();
    final first = frame(bodyCenter: nearHole);
    BodyView viewOf(FrameSnapshot frame) =>
        views.viewOf(0, frame, scale: 1 / 5);
    viewOf(first);

    // Each turn moves the body around the hole by less than an art pixel. Out
    // at the lensing sphere's edge, the second one moves its bent image more.
    final littleTurned = frame(bodyCenter: nearHole, azimuth: 0.0002);
    expect(viewOf(littleTurned).frame, same(first));
    final turned = frame(bodyCenter: nearHole, azimuth: 0.002);
    expect(viewOf(turned).frame, same(turned));
  });

  test('a crossfade between two views keeps both', () {
    final views = HeldBodyViews();
    FrameSnapshot outgoing() => frame(bodyCenter: beside);
    FrameSnapshot current() => frame(bodyCenter: beside, azimuth: 1);
    BodyView viewOf(FrameSnapshot frame) =>
        views.viewOf(0, frame, scale: 1 / 5);
    final firstOutgoing = outgoing();
    final firstCurrent = current();
    viewOf(firstOutgoing);
    viewOf(firstCurrent);

    // Each new frame looks as the first of its kind, so it is drawn from it.
    for (var tick = 0; tick < 2; tick++) {
      expect(viewOf(outgoing()).frame, same(firstOutgoing));
      expect(viewOf(current()).frame, same(firstCurrent));
    }
  });
}
