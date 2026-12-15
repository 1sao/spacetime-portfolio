import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

import '../../space/camera/turns.dart';
import '../../space/frame_snapshot.dart';
import '../../space/system/body.dart';
import '../../space/system/system.dart';
import '../../space/system/turbulence.dart';
import '../render/hole/lensing_radius.dart';

/// The frame that a body is drawn from, and its pose there.
typedef BodyView = ({FrameSnapshot frame, BodyPose pose});

/// Draws each body from the same earlier frame until the body looks different
/// by about an art pixel.
///
/// Every small turn of a body or of the camera moves a few of its colors past
/// the middle of an art pixel, so without this, its pixels never stand still.
class HeldBodyViews {
  /// In art pixels.
  static const _maxMove = 1.0;

  /// A crossfade draws each body in two frames.
  static const _viewsPerBody = 2;

  /// For each body, the last used view first.
  final _views = <int, List<_HeldView>>{};

  /// The view to draw the body at [index] of [frame] from. [scale] is the art
  /// pixels for each logical pixel.
  BodyView viewOf(
    int index,
    FrameSnapshot frame, {
    required double scale,
    required Turbulence gas,
  }) {
    final BodyView view = (frame: frame, pose: frame.bodies[index]);
    final look = _Appearance.of(view, scale, gas);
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
    required this.spinAngle,
    required this.gas,
    required this.light,
    required this.hole,
  });

  /// Null if the body is not fully in front of the camera.
  static _Appearance? of(BodyView view, double scale, Turbulence gas) {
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

    final side = spinAxis.anyPerpendicular;
    final artPixels = camera.focalLength * scale / depth;
    return _Appearance._(
      radius: sphere.radius * artPixels,
      reach: reach * artPixels,
      axis: seen(spinAxis),
      surface: seen(
        side * math.cos(spinAngle) + spinAxis.cross(side) * math.sin(spinAngle),
      ),
      spinAngle: spinAngle,
      gas: gas,
      light: seen(-sphere.center.normalized()),
      hole: _holeFrom(view, scale, reach: reach * artPixels),
    );
  }

  /// From the body to the hole, in art pixels, if the hole bends the rays to
  /// the body or its disk is in front of the body. Null if not.
  static Vector2? _holeFrom(
    BodyView view,
    double scale, {
    required double reach,
  }) {
    final (frame: FrameSnapshot(:camera, :screen), :pose) = view;
    final center = pose.sphere.center;
    // In front of the hole, a ray meets the body before it bends.
    if (center.dot(camera.forward) <= 0) return null;
    final body = camera.project(center, screen);
    final hole = camera.project(Vector3.zero(), screen);
    if (body == null || hole == null) return null;
    final fromBody = (hole - body) * scale;
    final holeReach =
        camera.projectedRadius(
          Vector3.zero(),
          math.max(lensingRadius, holeDiskOuterRadius),
        ) *
        scale;
    return fromBody.length < holeReach + reach ? fromBody : null;
  }

  /// The steps in which a cycle of the gas's shades looks smooth.
  static const _stepsPerShadeCycle = 12;

  /// In art pixels.
  final double radius;

  /// With the rings, in art pixels.
  final double reach;

  final Vector3 axis;

  /// To a point on the equator that turns with the body.
  final Vector3 surface;

  final double spinAngle;
  final Turbulence gas;
  final Vector3 light;
  final Vector2? hole;

  /// About how far the picture's points move between this look and [next], in
  /// art pixels.
  double moveTo(_Appearance next) {
    final turn = math.max(
      surface.distanceTo(next.surface),
      light.distanceTo(next.light),
    );
    final ringMove = axis.distanceTo(next.axis) * next.reach;
    final growth = 2 * (next.radius - radius).abs();
    final holeMove = switch ((hole, next.hole)) {
      (null, null) => 0.0,
      (final hole?, final nextHole?) => hole.distanceTo(nextHole),
      _ => double.infinity,
    };
    return math.max(
      math.max(turn * next.radius, ringMove),
      math.max(math.max(growth, holeMove), _gasMoveTo(next)),
    );
  }

  double _gasMoveTo(_Appearance next) {
    final Turbulence(:beltTurnsPerTurn, :shadeCycles, :shadeCyclesPerTurn) =
        next.gas;
    final spin = (next.spinAngle - spinAngle).abs();
    // The fastest belt turns on the planet, and the planet turns with it.
    final beltMove = beltTurnsPerTurn == 0
        ? 0.0
        : spin * (1 + 2 * beltTurnsPerTurn) * next.radius;
    final shadeSteps = shadeCycles == 0
        ? 0.0
        : spin * shadeCyclesPerTurn / (2 * math.pi) * _stepsPerShadeCycle;
    return math.max(beltMove, shadeSteps);
  }
}
