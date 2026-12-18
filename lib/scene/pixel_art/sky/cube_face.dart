import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart' show Vector3;

/// A face of the cube around the camera, on which the sky is stored. Mirrors
/// `shaders/include/sky/cube_face.glsl`.
///
/// A direction through a face is given by its two angles from the face's
/// middle, across and along the face, each from -pi/4 to pi/4. Equal angles,
/// not equal steps on the face, make a cell near a corner cover about as much
/// sky as one in the middle.
enum CubeFace {
  right,
  left,
  up,
  down,
  front,
  back;

  /// The face that [direction] goes through.
  static CubeFace facing(Vector3 direction) {
    final (x, y, z) = (direction.x.abs(), direction.y.abs(), direction.z.abs());
    if (x >= y && x >= z) return direction.x > 0 ? right : left;
    if (y >= z) return direction.y > 0 ? up : down;
    return direction.z > 0 ? front : back;
  }

  Vector3 get normal => _axes[index].normal;
  Vector3 get across => _axes[index].across;
  Vector3 get along => _axes[index].along;

  /// The angles of [direction] from this face's middle, across and along it.
  /// For a direction through another face, an angle is past pi/4. [direction]
  /// must point to the side of the cube that this face is on.
  ({double across, double along}) anglesOf(Vector3 direction) {
    final ahead = direction.dot(normal);
    assert(ahead > 0, '$direction is behind $this');
    return (
      across: math.atan(direction.dot(across) / ahead),
      along: math.atan(direction.dot(along) / ahead),
    );
  }

  /// The direction at [acrossAngle] and [alongAngle] from this face's middle,
  /// of length 1.
  Vector3 directionAt({
    required double acrossAngle,
    required double alongAngle,
  }) => (normal + across * math.tan(acrossAngle) + along * math.tan(alongAngle))
      .normalized();
}

final _axes = <({Vector3 normal, Vector3 across, Vector3 along})>[
  (normal: Vector3(1, 0, 0), across: Vector3(0, 0, 1), along: Vector3(0, 1, 0)),
  (
    normal: Vector3(-1, 0, 0),
    across: Vector3(0, 0, -1),
    along: Vector3(0, 1, 0),
  ),
  (normal: Vector3(0, 1, 0), across: Vector3(1, 0, 0), along: Vector3(0, 0, 1)),
  (
    normal: Vector3(0, -1, 0),
    across: Vector3(1, 0, 0),
    along: Vector3(0, 0, -1),
  ),
  (
    normal: Vector3(0, 0, 1),
    across: Vector3(-1, 0, 0),
    along: Vector3(0, 1, 0),
  ),
  (
    normal: Vector3(0, 0, -1),
    across: Vector3(1, 0, 0),
    along: Vector3(0, 1, 0),
  ),
];
