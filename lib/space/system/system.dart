import 'package:vector_math/vector_math_64.dart';

import '../../content/content.dart';
import '../camera/camera.dart';
import '../camera/direction_and_distance.dart';
import 'body.dart';
import 'body_look.dart';
import 'orbit.dart';

/// Light that passes nearer than √27 / 2 ≈ 2.6 event-horizon radii (world
/// units) falls in.
const holeShadowRadius = 2.6;

/// [Camera.project] and picking do not bend rays.
const holeLensingRadius = 8.0;

/// The disk of gas lies in the xz plane and goes in to the hole.
const holeDiskOuterRadius = 10.2;

/// In rad per unit of spin time, so the disk turns while the bodies spin.
const holeDiskSpinRate = 0.45;

/// Seen from here, the bodies' start points form one straight line.
const lineUpViewpoint = DirectionAndDistance(
  azimuth: 0,
  elevation: 0.08,
  distance: 36,
);

final Map<SectionId, Body> bodies = {
  SectionId.about: _body(
    alongLine: -8.6,
    towardViewpoint: 14.3,
    radius: 0.54,
    tilt: -0.06,
    spinRate: 0.77,
    obliquity: 0.12,
    look: KeplerLook.desert,
    cameraDistanceInRadii: 9.5,
  ),
  SectionId.work: _body(
    alongLine: -7.25,
    towardViewpoint: 5.8,
    radius: 1.24,
    tilt: -0.22,
    spinRate: 0.45,
    obliquity: 0.06,
    look: RingedLook.teal,
    cameraDistanceInRadii: 9.5,
  ),
  SectionId.personal: _body(
    alongLine: 6.6,
    towardViewpoint: 8.8,
    radius: 0.85,
    tilt: -0.15,
    spinRate: 0.59,
    obliquity: -0.69,
    look: RingedLook.gold,
    cameraDistanceInRadii: 9.5,
  ),
  SectionId.contact: _body(
    alongLine: 7.9,
    towardViewpoint: 16.4,
    radius: 0.39,
    tilt: -0.07,
    spinRate: 1,
    obliquity: 0.46,
    look: KeplerLook.ice,
    cameraDistanceInRadii: 9.5,
  ),
};

/// A body whose orbit starts in the plane of world x and the line of sight
/// from [lineUpViewpoint]. Seen from there, negative [alongLine] is left.
/// [tilt] turns the orbit, in rad, as in [Orbit].
Body _body({
  required double alongLine,
  required double towardViewpoint,
  required double radius,
  required double tilt,
  required double spinRate,
  required double obliquity,
  required BodyLook look,
  required double cameraDistanceInRadii,
}) {
  final toViewpoint = lineUpViewpoint.toVector3().normalized();
  return Body(
    orbit: Orbit(
      start: Vector3(alongLine, 0, 0) + toViewpoint * towardViewpoint,
      tilt: tilt,
    ),
    radius: radius,
    spinRate: spinRate,
    obliquity: obliquity,
    look: look,
    cameraDistanceInRadii: cameraDistanceInRadii,
  );
}

/// Where a section without a body sees the hole from.
const holeViewpoint = DirectionAndDistance(
  azimuth: 0,
  elevation: 0.087,
  distance: 15,
);
