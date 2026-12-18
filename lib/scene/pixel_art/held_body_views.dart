import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

import '../../space/camera/turns.dart';
import '../../space/frame_snapshot.dart';
import '../../space/system/body.dart';
import '../../space/system/system.dart';
import '../render/hole/lensing_radius.dart';

/// The frame that a body is drawn from, and its pose there.
typedef BodyView = ({FrameSnapshot frame, BodyPose pose});

/// Draws each body from the same earlier frame until the body looks different
/// by about an art pixel.
///
/// Every small turn of a body or of the camera moves a few of its colors past
/// the middle of an art pixel, so without this, its pixels never stand still.
///
/// A body near the hole is drawn from each frame as it comes. The lens
/// magnifies the body's moves, so a held view would leave the body's bent
/// image still and then make it jump.
class HeldBodyViews {
  /// In art pixels.
  static const _maxMove = 1.0;

  /// A crossfade draws each body in two frames.
  static const _viewsPerBody = 2;

  /// For each body, the last used view first.
  final _views = <int, List<_HeldView>>{};

  /// The view to draw the body at [index] of [frame] from. [scale] is the art
  /// pixels for each logical pixel.
  BodyView viewOf(int index, FrameSnapshot frame, {required double scale}) {
    final BodyView view = (frame: frame, pose: frame.bodies[index]);
    final look = _Appearance.of(view, scale);
    if (look == null) return view;
    final held = _views.putIfAbsent(index, () => []);
    final match = held.indexWhere((held) => held.look.moveTo(look) < _maxMove);
    final shown = match < 0 ? _HeldView(view, look) : held.removeAt(match);
    held.insert(0, shown);
    if (held.length > _viewsPerBody) held.removeLast();
    return shown.view;
  }
}

class _HeldView {
  const _HeldView(this.view, this.look);

  final BodyView view;
  final _Appearance look;
}

/// What the picture of a body depends on. The directions are as the camera sees
/// them: to its right, up, and toward it.
class _Appearance {
  const _Appearance._({
    required this.radius,
    required this.reach,
    required this.axis,
    required this.surface,
    required this.light,
  });

  /// Null if the body is not fully in front of the camera, or is near the
  /// hole.
  static _Appearance? of(BodyView view, double scale) {
    final (frame: FrameSnapshot(:camera), :pose) = view;
    final BodyPose(:sphere, :spinAxis, :spinAngle, :reach) = pose;
    final toBody = sphere.center - camera.position;
    final depth = toBody.dot(camera.forward);
    if (depth <= reach) return null;

    final back = -toBody.normalized();
    final right = camera.up.cross(back).normalized();
    final up = back.cross(right);
    Vector3 seen(Vector3 direction) =>
        Vector3(direction.dot(right), direction.dot(up), direction.dot(back));

    final artPixels = camera.focalLength * scale / depth;
    if (_isNearHole(view, scale, reach: reach * artPixels)) return null;

    final side = spinAxis.anyPerpendicular;
    return _Appearance._(
      radius: sphere.radius * artPixels,
      reach: reach * artPixels,
      axis: seen(spinAxis),
      surface: seen(
        side * math.cos(spinAngle) + spinAxis.cross(side) * math.sin(spinAngle),
      ),
      light: seen(-sphere.center.normalized()),
    );
  }

  /// Whether the hole bends the rays to the body, or its disk is in front of
  /// the body. [reach] is in art pixels.
  static bool _isNearHole(
    BodyView view,
    double scale, {
    required double reach,
  }) {
    final (frame: FrameSnapshot(:camera, :screen), :pose) = view;
    final center = pose.sphere.center;
    // In front of the hole, a ray meets the body before it bends.
    if (center.dot(camera.forward) <= 0) return false;
    final body = camera.project(center, screen);
    final hole = camera.project(Vector3.zero(), screen);
    if (body == null || hole == null) return false;
    final fromBody = (hole - body) * scale;
    final holeReach =
        camera.projectedRadius(
          Vector3.zero(),
          math.max(lensingRadius, holeDiskOuterRadius),
        ) *
        scale;
    return fromBody.length < holeReach + reach;
  }

  /// In art pixels.
  final double radius;

  /// With the rings, in art pixels.
  final double reach;

  final Vector3 axis;

  /// To a point on the equator that turns with the body.
  final Vector3 surface;

  final Vector3 light;

  /// About how far the picture's points move between this look and [next], in
  /// art pixels.
  double moveTo(_Appearance next) {
    final turn = math.max(
      surface.distanceTo(next.surface),
      light.distanceTo(next.light),
    );
    final ringMove = axis.distanceTo(next.axis) * next.reach;
    final growth = 2 * (next.radius - radius).abs();
    return math.max(math.max(turn * next.radius, ringMove), growth);
  }
}
