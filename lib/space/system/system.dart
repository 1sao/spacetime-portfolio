import 'package:vector_math/vector_math_64.dart';

import '../../content/content.dart';
import '../camera/camera.dart';
import '../camera/camera_settings.dart';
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
final lineUpViewpoint = lineUpViewpointOf(const CameraSettings());

DirectionAndDistance lineUpViewpointOf(CameraSettings settings) =>
    DirectionAndDistance(
      azimuth: 0,
      elevation: settings[.landingElevation],
      distance: settings[.landingDistance],
    );

final Map<SectionId, Body> bodies = bodiesOf(const CameraSettings());

Map<SectionId, Body> bodiesOf(CameraSettings settings) => {
  SectionId.about: _body(
    lineUpViewpoint: lineUpViewpointOf(settings),
    alongLine: -15,
    towardViewpoint: -1,
    radius: 0.65,
    tilt: 0.22,
    spinRate: 0.77,
    obliquity: 0.4,
    look: KeplerLook.desert,
    cameraDistanceInRadii: settings[.aboutDistance],
    cameraLift: settings[.aboutLift],
  ),
  SectionId.work: _body(
    lineUpViewpoint: lineUpViewpointOf(settings),
    alongLine: -7,
    towardViewpoint: 10,
    radius: 1.1,
    tilt: -0.16,
    spinRate: 0.45,
    obliquity: 0.12,
    look: RingedLook.teal,
    cameraDistanceInRadii: settings[.workDistance],
    cameraLift: settings[.workLift],
  ),
  SectionId.personal: _body(
    lineUpViewpoint: lineUpViewpointOf(settings),
    alongLine: 6.6,
    towardViewpoint: 8.7,
    radius: 0.85,
    tilt: 0.34,
    spinRate: 0.59,
    obliquity: -0.2,
    look: RingedLook.gold,
    cameraDistanceInRadii: settings[.personalDistance],
    cameraLift: settings[.personalLift],
  ),
  SectionId.contact: _body(
    lineUpViewpoint: lineUpViewpointOf(settings),
    alongLine: 13.5,
    towardViewpoint: 1.5,
    radius: 0.5,
    tilt: -0.28,
    spinRate: 1,
    obliquity: 0.25,
    look: KeplerLook.ice,
    cameraDistanceInRadii: settings[.contactDistance],
    cameraLift: settings[.contactLift],
  ),
};

/// Where the bodies are in their orbits while the page shows [section].
double orbitTimeOf(
  SectionId section, [
  CameraSettings settings = const CameraSettings(),
]) =>
    settings[switch (section) {
      .about => .aboutOrbitTime,
      .work => .workOrbitTime,
      .personal => .personalOrbitTime,
      .contact => .contactOrbitTime,
      .credits => .creditsOrbitTime,
    }];

/// A body whose orbit starts in the plane of world x and the line of sight
/// from [lineUpViewpoint]. Seen from there, negative [alongLine] is left.
/// [tilt] turns the orbit, in rad, as in [Orbit].
Body _body({
  required DirectionAndDistance lineUpViewpoint,
  required double alongLine,
  required double towardViewpoint,
  required double radius,
  required double tilt,
  required double spinRate,
  required double obliquity,
  required BodyLook look,
  required double cameraDistanceInRadii,
  required double cameraLift,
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
    cameraLift: cameraLift,
  );
}

/// Where a section without a body sees the hole from.
final holeViewpoint = holeViewpointOf(const CameraSettings());

DirectionAndDistance holeViewpointOf(CameraSettings settings) =>
    DirectionAndDistance(
      azimuth: 0,
      elevation: settings[.creditsElevation],
      distance: settings[.creditsDistance],
    );
